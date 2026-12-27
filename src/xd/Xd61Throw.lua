-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- xdthrow2 (XD-THROW-2, user bug 2026-12-25): THE BALL IN THE THROWER'S HAND. No game data here.
-- User: "when Michael puts his hand out to throw a ball the ball isn't sitting in his hand ... his hand closes getting
-- ready to throw it but it's not around the ball". Dolphin (bfx1 frames/b224g D684..D706, catch1 wc9): the ball sits in
-- his right hand through the wind-up and leaves it at the top of the swing.
-- FROM DATA (the cache's wzx_throw_monster, ball row 4's throw event 107; every wzx_throw_* the same shape): record #1 is
--   the ball MODEL (no clip, keys 0 / 0) on role 4 (Place2's code: the joint's place + turn) at motion-row joint SLOT 7;
--   the trainers' motion rows name a LOCATOR there (pkx_rinto_0101 m1: slot 7 -> joint 7; agent3: slot 7 -> joint 5),
--   a joint with no skin of its own.
-- FROM DATA (the pkx DATs' JObj references, read from the user's disc by the kit tool xd/throw2/tools/robj.lua, the way
--   colosseum/Robj36Import reads them): those locators carry a POSITION reference (RObj flags 0x90000001) to the hand
--   joint (rinto_0101: joint 7 -> 63, joint 8 -> 63; agent3_m_0101: joint 5 -> 44) - Colosseum's Wes has the same rig
--   (battle/fx/Attach3: slot 6 -> joint 1 -> the snag hand). The XD import does not keep the references (no
--   colosseum_robj36.lua in the XD cache: V36 CANDIDATE), so the port's locator stayed at its own place: the ball hung
--   beside Michael's head while his empty hand went through the throw (run t1, kit out/crop_t1.jpg).
-- FROM DATA (the clip): the locator's own track is still until the release and then flies the ball's arc away from the
--   hand (rinto throw clip: joint 7 still to frame ~19, then 7 -> 24 units forward and up by frame 33) - i.e. the game
--   lets go of the reference at the release (RObj animation, not read: RECONSTRUCTED as "the locator's own place starts
--   to move"). So: the held ball takes the hand's place (and the locator's turn, role 4) until the locator moves, then
--   the locator's own place; it goes when the next sequence starts after the release (the OPEN / the catch's flight:
--   Dolphin D708 shows one ball, the port drew both for 20 ticks - RECONSTRUCTED).
-- Where the references are missing (cache 35): the locator's reference = the joint sitting exactly on it in the
--   model's bind pose (M.bindTwin, RECONSTRUCTED; matches the disc's references for MICHAEL and the agent / sailor
--   trainers - kit xd/throw2 NOTES; agent_m_a* / agent_f_a1 / kenkyuin_a1 get no guess = the old placement).
-- Off: XDTHROW2=0 (M.ON = false = the old placement).

local M = {}
M.ON = not (os.getenv and os.getenv("XDTHROW2") == "0")
M.EPS = 0.05 -- the locator's own place has moved (model units) = the release
M.stats = { held = 0, released = 0, hidden = 0, guessed = 0, fromData = 0 }

local function skelOf(a) return a and a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton end

-- (pure) the joint (0-based) at locator j's place in a bind-pose world list (within 0.001), skipping j's siblings
-- (the twin locators: rinto 7 / 8 share a place and a parent) and its own children; the lowest index wins. Checked on
-- the disc's references (kit tools/bind.lua): 104 of 113 position references; every trainer locator the throws use
-- except agent_m_a* / agent_f_a1 / kenkyuin_a1 (their locator is not on its target in the bind pose: nil here)
function M.bindTwin(world, joints, j)
  local w = world[j + 1]
  local pj = joints[j + 1] and joints[j + 1].parent
  if not (w and pj) then return nil end
  local function under(i1)
    local q, g = joints[i1].parent, 0
    while q and q > 0 and g < 256 do if q == j + 1 then return true end; q = joints[q] and joints[q].parent; g = g + 1 end
    return false
  end
  for i1 = 1, #joints do
    local v = world[i1]
    if i1 ~= j + 1 and v and joints[i1].parent ~= pj and not under(i1) then
      if (v[4] - w[4]) ^ 2 + (v[8] - w[8]) ^ 2 + (v[12] - w[12]) ^ 2 < 1e-6 then return i1 - 1 end
    end
  end
  return nil
end

-- the reference target (0-based) of locator joint j on actor a, or nil
function M.target(f, a, j)
  local sk = skelOf(a)
  if not (sk and j and j >= 0 and j < (sk.n or 0)) then return nil end
  sk._th2 = sk._th2 or {}
  local c = sk._th2[j]
  if c ~= nil then return c or nil end
  local t
  -- the JObj references when the cache has them (V36: colosseum_robj36.lua through field/Robj36, or a skeleton that
  -- already carries them): 1-based { joint, target, flags }, flags & 0xF = 1 a position reference
  local list = sk.cnst35
  if not list and f and a.m and a.m.rec then
    local okR, R = pcall(require, "src.colosseum.field.Robj36")
    local d = okR and R.doc and R.doc(f)
    local e = d and d.models and d.models[require("src.colosseum.Robj36Import").key(a.m.rec.archive, a.m.rec.name)]
    if e and (not e.joints or e.joints == sk.n) then list = e.list end
  end
  if list then
    for _, l in ipairs(list) do
      if l.joint == j + 1 and (l.flags or 0) % 16 == 1 and l.target then t = l.target - 1 end
    end
    if t then M.stats.fromData = M.stats.fromData + 1 end
  end
  if not t and not list and sk.joints then
    -- RECONSTRUCTED: the joint sitting exactly on the locator in the bind pose (not its sibling, not its child)
    local okP = pcall(sk.pose, sk, nil, 0)
    if okP then t = M.bindTwin(sk.world, sk.joints, j) end
    if t then M.stats.guessed = M.stats.guessed + 1 end
  end
  sk._th2[j] = t or false
  return t
end

-- (pure) world place of a joint's posed matrix w (row-major 3 x 4) for an actor at (x, y, z) turned by facing (deg)
local function toWorld(a, x, y, z)
  local r = math.rad(a.facing or 0)
  local c, s = math.cos(r), math.sin(r)
  return (a.x or 0) + c * x + s * z, (a.y or 0) + y, (a.z or 0) - s * x + c * z
end

local function isThrow(s) return s and s.def and type(s.def.name) == "string" and s.def.name:match("^wzx_throw_") ~= nil end
M.isThrow = isThrow

-- the held model's place for record r of sequence s now: x, y, z, W16 (or nil = leave SeqPlayer1's)
function M.place(app, s, e)
  local r, a = e.r, s.a
  if not (r and r.type == 2 and (r.role or 0) ~= 0 and r.joint ~= 0x10 and s.row and s.row.j and a) then return nil end
  if (r.flags or 0) % 2 == 1 then return nil end -- a rider: its anchor scene's
  local j = s.row.j[r.joint or 0]
  local sk = skelOf(a)
  if not (j and j >= 0 and sk) then return nil end
  local t = M.target(app.f, a, j)
  if not t then return nil end
  pcall(sk.pose, sk, a.clip, a.frame or 0)
  local wj, wt = sk.world[j + 1], sk.world[t + 1]
  if not (wj and wt) then return nil end
  e.th2 = e.th2 or { x = wj[4], y = wj[8], z = wj[12] }
  local st = e.th2
  if not st.released then
    local d = math.sqrt((wj[4] - st.x) ^ 2 + (wj[8] - st.y) ^ 2 + (wj[12] - st.z) ^ 2)
    if d > M.EPS then st.released = true; st.releasedAt = s.clock or 0; M.stats.released = M.stats.released + 1 end
  end
  local lx, ly, lz
  if st.released then lx, ly, lz = wj[4], wj[8], wj[12] else lx, ly, lz = wt[4], wt[8], wt[12]; M.stats.held = M.stats.held + 1 end
  local x, y, z = toWorld(a, lx, ly, lz)
  -- role 4 (and 2 / 5 / 7): the locator's turn (columns normalised), then the battler's facing
  local W16
  if r.role == 2 or r.role == 4 or r.role == 5 or r.role == 7 then
    local okO, R = pcall(function() return require("src.xd.Xd40Ori").jointRot(a, j) end)
    if okO and R then W16 = { R[1][1], R[1][2], R[1][3], x, R[2][1], R[2][2], R[2][3], y, R[3][1], R[3][2], R[3][3], z, 0, 0, 0, 1 } end
  end
  return x, y, z, W16
end

-- after SeqPlayer1.update: the throw's held ball on the hand; gone once another sequence starts after its release
function M.after(app, s)
  if not (M.ON and app and app.xd17 and isThrow(s)) then return end
  for _, e in ipairs(s.models or {}) do
    if e.live and e.a and not e.ride then
      local x, y, z, W16 = M.place(app, s, e)
      if x then
        e.a.x, e.a.y, e.a.z = x, y, z
        e.a.world = W16 and function() return W16 end or nil
      end
      local st = e.th2
      if st and st.released then
        local tick = require("src.colosseum.battle.fx.SeqPlayer1").TICK or 60
        for _, q in ipairs(app.fx1seqs or {}) do
          if q ~= s and (q.t0 or 0) > (s.t0 or 0) + (st.releasedAt or 0) / tick then st.gone = true end
        end
      end
      if st and st.gone then e.live = false; M.stats.hidden = M.stats.hidden + 1 end
    end
  end
end

function M.install()
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  if SP._xdthrow2 then return end
  SP._xdthrow2 = true
  local oUpdate = SP.update
  SP.update = function(app, s)
    local alive = oUpdate(app, s)
    local ok, err = pcall(M.after, app, s)
    if not ok then M.lastError = tostring(err) end
    return alive
  end
end

return M
