-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WHERE A SEQUENCE'S SCENES ARE (fx round 2, user bug: "the ball must be
-- visible in the send-out, the switches and the snag"). Round 1 put every
-- type-2 scene at its battler, turned with it, at scale 1, and let the ball
-- ride the path scene's most-moving joint: the snag's LAND / SHAKE balls
-- landed at the POKeMON's feet while the sequences' cameras look at the
-- stage's centre, and the send-out ball sat at scale 1 under the OPEN shot.
--
-- FROM CODE (start.dol), each type-2 record's start (0x801D91EC):
--   * S = the effect scale (0x801D9950): the battler's size class (character
--     +0x10 = the .pkx's +0x0C: -2 .. 3) x the move's special case (handler
--     +0x2C move / +0x2E kind) - both read from the code at import (Fx2Import).
--   * T / R = the battler's root position / turn, or - record flags bit 0 and
--     an anchor record whose scene exists - that scene's root (0x801DCDA8).
--   * flags bit 2: only the scale is set (S; bit 4: y = 1): the scene stays
--     where its DAT puts it - the stage's origin (the LAND / SHAKE / MISS
--     paths, whose cameras are placed at the origin too: sequence flag 4).
--   * body +0x10 (run-time +0x94) set: the scene at T / R (scale S unless the
--     role is 3 / 5 / 6 / 7) and, role != 0, the BATTLER constrained to the
--     scene's joint body +0x14 (0x800E4AC0 on the battler's root): the
--     POKeMON drawn into / out of the ball (OUT, DOWN-IN, SNATCH).
--   * else role 0: nothing placed; role 1..7: the scene's root CONSTRAINED to
--     a joint (0x800E4AC0 / per frame 0x800ED4D4): the battler's motion row
--     joint (0x801D97F0), or - flags bit 0 - the anchor scene's joint
--     (header +0x64). The role is the constraint mode (0x803155B0's table):
--     1 position, 2 rotation, 3 scale, 4 position + rotation, 5 rotation +
--     scale, 6 position + scale, 7 all; the components it does not take come
--     from 0x803726A0's table: S, T and R.
--   * type 6 (0x801D84F4 case 6, table 0x803725E4): 2 hides the battler, 3
--     shows it (0x801DA4E8); 0 / 1 close / open its eyes (not drawn here).
-- RECONSTRUCTED: the constraint's offsets are taken as zero (the code zeroes
-- them when it attaches, 0x800E4AC0 with r7 = 1); body +0x18 bits 0x10 / 0x20
-- (a half-way offset, a light set) are not applied; a scene's root is
-- replaced by its placement (HSD's setters write the root joint).

local SP = require("src.colosseum.battle.fx.SeqPlayer1")

local M = {}
M.OFF = false
M.GAME_AXES = true -- fx r3: world-placed scenes turned from the game's battle axes to the port's (battle/fx/CamAxes3)
M.stats = { placed = 0, riders = 0, battler = 0, hides = 0, shows = 0, noData = 0 }

function M.data(f)
  if not f then return nil end
  if f._fx2 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, require("src.colosseum.battle.fx.Fx2Import").PATH)
    f._fx2 = ok and type(v) == "table" and v.seqs and v or false
  end
  return f._fx2 or nil
end

-- ---- 3 x 4 row-major matrices ------------------------------------------------------------------
local function mul(a, b)
  local o = {}
  for r = 0, 2 do
    local a1, a2, a3, a4 = a[r * 4 + 1], a[r * 4 + 2], a[r * 4 + 3], a[r * 4 + 4]
    o[r * 4 + 1] = a1 * b[1] + a2 * b[5] + a3 * b[9]
    o[r * 4 + 2] = a1 * b[2] + a2 * b[6] + a3 * b[10]
    o[r * 4 + 3] = a1 * b[3] + a2 * b[7] + a3 * b[11]
    o[r * 4 + 4] = a1 * b[4] + a2 * b[8] + a3 * b[12] + a4
  end
  return o
end
M.mul = mul
local inv = require("src.colosseum.battle.fx.Fx2Import").inv34

-- decompose: position, rotation (3 x 3, unit columns), scale (column lengths)
local function split(m)
  local sx = math.sqrt(m[1] ^ 2 + m[5] ^ 2 + m[9] ^ 2)
  local sy = math.sqrt(m[2] ^ 2 + m[6] ^ 2 + m[10] ^ 2)
  local sz = math.sqrt(m[3] ^ 2 + m[7] ^ 2 + m[11] ^ 2)
  local function d(v, s) return s > 1e-9 and v / s or 0 end
  local R = { d(m[1], sx), d(m[2], sy), d(m[3], sz), d(m[5], sx), d(m[6], sy), d(m[7], sz), d(m[9], sx), d(m[10], sy), d(m[11], sz) }
  return { m[4], m[8], m[12] }, R, { sx, sy, sz }
end
M.split = split
local function compose(p, R, s)
  return { R[1] * s[1], R[2] * s[2], R[3] * s[3], p[1], R[4] * s[1], R[5] * s[2], R[6] * s[3], p[2],
    R[7] * s[1], R[8] * s[2], R[9] * s[3], p[3] }
end
M.compose = compose
local function yawR(deg)
  local r = math.rad(deg or 0)
  local c, s = math.cos(r), math.sin(r)
  return { c, 0, s, 0, 1, 0, -s, 0, c }
end
local function frameOf(track, fr)
  local n = track.frames or 0
  local f = math.max(0, math.min(n, math.floor(fr)))
  local o = f * 12
  local m = track.m
  if not m[o + 12] then return nil end
  return { m[o + 1], m[o + 2], m[o + 3], m[o + 4], m[o + 5], m[o + 6], m[o + 7], m[o + 8], m[o + 9], m[o + 10], m[o + 11], m[o + 12] }
end
M.frameOf = frameOf

-- the actor's model matrix (FieldActor: T * Ry(facing)) as 3 x 4
local function actorMatrix(a)
  if a.world and a._fx2world then
    local w = a:world()
    return { w[1], w[2], w[3], w[4], w[5], w[6], w[7], w[8], w[9], w[10], w[11], w[12] }
  end
  local R = yawR(a.facing)
  return compose({ a.x or 0, a.y or 0, a.z or 0 }, R, { 1, 1, 1 })
end

-- a joint's world matrix of a drawn model (its skeleton posed at its frame)
local function actorJoint(a, j)
  local sk = a and a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
  if not (sk and j and j >= 0 and j < sk.n) then return nil end
  pcall(sk.pose, sk, a.clip, a.frame or 0)
  -- fx r3: a locator joint's position reference (RObj) to its target's final place (battle/fx/Attach3)
  local m = require("src.colosseum.battle.fx.Attach3").world(sk, j + 1)
  if not m then return nil end
  return mul(actorMatrix(a), m)
end
M.actorJoint = actorJoint

-- the battler's motion-row joint of a record's slot (0x801D97F0; slot 0x10 = the model's last joint)
local function battlerJoint(s, r)
  local a = s.a
  local slot = r.joint or 0
  local j
  if slot == 0x10 then
    local sk = a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
    j = sk and sk.n - 1
  else
    j = s.row and s.row.j and s.row.j[slot]
  end
  if j and j >= 0 then return actorJoint(a, j) end
  -- no skeleton / no joint: the battler's middle (SeqPlayer1's fallback)
  return compose({ a.x or 0, (a.y or 0) + SP.HEIGHT, a.z or 0 }, yawR(a.facing), { 1, 1, 1 })
end

-- the effect scale: size class x the move's special case (0x801D9950)
function M.scaleOf(D, a, move, kind)
  local cls = a and a.info and a.info.size or 0
  local s = (D.size and D.size[cls]) or (D.size and D.size[0]) or 1
  local ms = move and D.moveScale and D.moveScale[move]
  if ms and kind and ms[kind] then s = s * ms[kind] end
  return s
end

-- the record's scene clip frame now (0.5 a tick from its start)
local function sceneFrame(s, i, clock)
  return math.max(0, ((clock or 0) - (s.starts[i] or 0)) * 0.5)
end

-- the world matrix of scene record i's joint j (0-based) at the scene's frame: the placed root x the joint's
-- track (path scenes) or the drawn model's skeleton (mesh scenes)
local function sceneJoint(s, i, j, clock)
  local pl = s.fx2place and s.fx2place[i]
  if not pl then return nil end
  local x = s.fx2ext and s.fx2ext[i]
  if pl.actor then
    local m = actorJoint(pl.actor, j)
    if m then return m end
  end
  local tr = x and x.tracks and x.tracks[j]
  local rel = tr and frameOf(tr, sceneFrame(s, i, clock))
  if rel then return mul(pl.root, rel) end
  return pl.root
end
M.sceneJoint = sceneJoint

-- place every started type-2 record of sequence s (called after SeqPlayer1.update)
function M.update(app, s)
  if M.OFF then return end
  local D = M.data(app.f)
  local ext = D and D.seqs and D.seqs[s.id]
  if not ext then M.stats.noData = M.stats.noData + 1; return end
  s.fx2ext = ext
  s.fx2place = s.fx2place or {}
  local clock = s.clock or 0
  local recs = s.def.recs
  local byId = {}
  for i, r in ipairs(recs) do byId[r.id] = i end
  local S = M.scaleOf(D, s.a, s.move, s.moveKind)
  -- the drawn models by record
  local modelOf = {}
  for _, e in ipairs(s.models) do
    for i, r in ipairs(recs) do if r == e.r then modelOf[i] = e end end
  end
  local battlerSet = nil
  for i, r in ipairs(recs) do
    local x = ext[i] or {}
    if r.type == 6 and s.started[i] and not (s.fx2done6 and s.fx2done6[i]) then
      s.fx2done6 = s.fx2done6 or {}
      s.fx2done6[i] = true
      if x.small == 2 then s.a.hidden = true; M.stats.hides = M.stats.hides + 1
      elseif x.small == 3 then s.a.hidden = false; s.a.fade = 1; M.stats.shows = M.stats.shows + 1
      elseif x.small == 5 then M.hold(s.a) -- fx r5: 0x801DCF00 keeps the battler where its constraint put it
      elseif x.small == 6 then M.unhold(s.a) end -- fx r5: 0x801DCEA8 lets it go (Fly / Bounce / Sky Attack ...)
    end
    if r.type == 2 and s.started[i] and x.body then
      local b = x.body
      local fl = r.flags or 0
      local fr = sceneFrame(s, i, clock)
      local rootF = x.root and frameOf(x.root, fr) or { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0 }
      -- T / R: the battler's root, or the anchor scene's root (flags bit 0)
      local T, R = { s.a.x or 0, s.a.y or 0, s.a.z or 0 }, yawR(s.a.facing)
      local ai = fl % 2 == 1 and (r.anchor or 0) > 0 and byId[r.anchor]
      if ai and s.fx2place[ai] then
        local p, rr = split(s.fx2place[ai].root)
        T, R = p, rr
      end
      local role = r.role or 0
      local root
      if math.floor(fl / 4) % 2 == 1 then
        -- scale only: where the DAT puts it (the stage's origin), at S
        local p, rr = split(rootF)
        local sy = math.floor(fl / 16) % 2 == 1 and 1 or S
        root = compose(p, rr, { S, sy, S })
        if M.GAME_AXES then root = require("src.colosseum.battle.fx.CamAxes3").worldMatrix(root, app) end -- fx r3: the game's world axes turned onto the port's battle (CamAxes3); cbfx12: app (XD keeps R_YAW)
      elseif (b.jmode or 0) ~= 0 then
        local sc = (role == 3 or role == 5 or role == 6 or role == 7) and 1 or S
        root = compose(T, R, { sc, sc, sc })
        if role ~= 0 then battlerSet = { i = i, role = role, j = b.jidx or 0, T = T, R = R } end
      elseif role == 0 then
        root = rootF
        if M.GAME_AXES then root = require("src.colosseum.battle.fx.CamAxes3").worldMatrix(root, app) end -- fx r3 (CamAxes3); cbfx12: app
      else
        -- constrained to a joint: the anchor scene's (flags bit 0) or the battler's
        local J
        if ai then J = sceneJoint(s, ai, x.w64 or 0, clock) else J = battlerJoint(s, r) end
        J = J or compose(T, R, { 1, 1, 1 })
        local jp, jr, js = split(J)
        local posC = role == 1 or role == 4 or role == 6 or role == 7
        local rotC = role == 2 or role == 4 or role == 5 or role == 7
        local sclC = role == 3 or role == 5 or role == 6 or role == 7
        root = compose(posC and jp or T, rotC and jr or R, sclC and js or { S, S, S })
        if ai then M.stats.riders = M.stats.riders + 1 end
      end
      local pl = s.fx2place[i] or {}
      pl.root = root
      s.fx2place[i] = pl
      M.stats.placed = M.stats.placed + 1
      local e = modelOf[i]
      if e and e.a then
        pl.actor = e.a
        -- the model's own root joint is replaced by the placement (HSD's setters write the root)
        local ri = x.root and inv(rootF)
        local W = ri and mul(root, ri) or root
        local W16 = { W[1], W[2], W[3], W[4], W[5], W[6], W[7], W[8], W[9], W[10], W[11], W[12], 0, 0, 0, 1 }
        e.a.world = function() return W16 end
        e.a.x, e.a.y, e.a.z = W[4], W[8], W[12]
      end
    end
  end
  -- the battler constrained to a scene's joint (OUT / DOWN-IN / SNATCH): its model matrix from the joint
  local a = s.a
  if battlerSet and not a.hidden then
    local J = sceneJoint(s, battlerSet.i, battlerSet.j, clock)
    if J then
      local jp, jr, js = split(J)
      local role = battlerSet.role
      local posC = role == 1 or role == 4 or role == 6 or role == 7
      local rotC = role == 2 or role == 4 or role == 5 or role == 7
      local sclC = role == 3 or role == 5 or role == 6 or role == 7
      local W = compose(posC and jp or battlerSet.T, rotC and jr or battlerSet.R, sclC and js or { 1, 1, 1 })
      local W16 = { W[1], W[2], W[3], W[4], W[5], W[6], W[7], W[8], W[9], W[10], W[11], W[12], 0, 0, 0, 1 }
      a.world = function() return W16 end
      a._fx2world = s
      M.stats.battler = M.stats.battler + 1
    end
  elseif a._fx2world == s then
    M.release(a)
  end
end

-- the battler back to its own model matrix (fx r5: unless a type-6 5 holds it)
function M.release(a)
  if a and a._fx2world then
    if a._fx5hold then
      local W16 = a._fx5hold
      a.world = function() return W16 end
      a._fx2world = "hold"
      return
    end
    a.world = nil; a._fx2world = nil
  end
end

-- fx r5: type 6 command 5 (0x801DCF00): character +0x18 bit 2 set, a constrained model keeps its current
-- matrix (0x800E7290 into character +0x5C) - the battler stays where the sequence's scene left it (Fly's first
-- turn: up in the sky) after the scene ends; command 6 (0x801DCEA8) clears the bit and releases it (0x800E6DCC).
-- Both then reset the battler's motion (0x801DEF0C (1, 0): not ported).
function M.hold(a)
  if not (a and a._fx2world and a.world) then return end
  local ok, w = pcall(a.world, a)
  if ok and type(w) == "table" then
    local W16 = {}
    for i = 1, 16 do W16[i] = w[i] or ((i == 1 or i == 6 or i == 11 or i == 16) and 1 or 0) end
    a._fx5hold = W16
    M.stats.holds = (M.stats.holds or 0) + 1
  end
end
function M.unhold(a)
  if not a then return end
  a._fx5hold = nil
  if a._fx2world == "hold" then a.world = nil; a._fx2world = nil end
end

-- a record's particle place: a rider (flags bit 0) on its anchor scene's joint (header +0x64)
function M.anchorOf(app, s, r)
  if M.OFF or not (s.fx2place and s.fx2ext and r and (r.flags or 0) % 2 == 1 and (r.anchor or 0) > 0) then return nil end
  local w64 = 0
  for k, x in ipairs(s.def.recs) do if x == r then w64 = (s.fx2ext[k] and s.fx2ext[k].w64) or 0 end end
  for i, x in ipairs(s.def.recs) do
    if x.id == r.anchor and x.type == 2 and s.fx2place[i] then
      local J = sceneJoint(s, i, w64, s.clock)
      if J then return J[4], J[8], J[12] end
    end
  end
  return nil
end

function M.install()
  if SP._fx2place then return end
  SP._fx2place = true
  local oUpdate, oAnchor = SP.update, SP.anchorOf
  function SP.update(app, s)
    local alive = oUpdate(app, s)
    local ok, err = pcall(M.update, app, s)
    if not ok then M.lastError = tostring(err) end
    if not alive and s.a and s.a._fx2world == s then M.release(s.a) end
    return alive
  end
  function SP.anchorOf(app, s, r)
    local ok, x, y, z = pcall(M.anchorOf, app, s, r)
    if ok and x then return x, y, z end
    return oAnchor(app, s, r)
  end
end

return M
