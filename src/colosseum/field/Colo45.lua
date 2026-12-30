-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 45: NATIVE 97'S CHARACTER PART - the colosseums' entrances (user bug: the
-- challengers' entrance between rounds), over models/PropAnim's native 97 (wrapped).
--
-- The colosseum rooms' round scenes (e.g. D4_casino_colo functions 5-12: the crowd sounds
-- 105 / 106, the event camera 42 / 46, the camera 36 / 40 / 41 / 140 / 141, the round's
-- set 97 (room, 162 / 171, mode, character), the challenger's line 54, then the battle)
-- bring the challenger in on a lift / through a gate: native 97 with a character.
-- FROM THE GAME'S CODE (0x80116470, start.dol USA):
--   * mode bit 0x20 (with clip +5 / +6): the character is put ON the set's joint (the
--     door row's +0x08 byte, 0x801845E4 with the row's +0x14 word) at offset 0
--     (0x801860F8 (0, 0, 0)): it rides the set while its clip plays (a lift rising).
--   * modes 1 / 2 / 0x81 / 0x82: the set's OPEN clip plays and is waited for, then the
--     character is taken off any set (mode 2: 0x80184470) and PLACED at the joint's world
--     position (0x800EE150 / 0x800EE3BC), mode 2 25.0 further along z (sda2 -0x66F8), then
--     the CLOSE clip.
-- RECONSTRUCTED: the rider follows the joint's position only (no turn; mode 2's turn
-- 0x8018C0A8 is not ported); 0x8018805C /
-- 0x8018A280 (mode 1's speed / state calls) are not ported; a later script placement of
-- that character (native 59 / 61) ends a ride.
--
-- Also: a path given to a row in the frame it is shown (native 50, then 72 / 73 / 74 before the
-- field places it) is held and handed to the row's actor (the port dropped it: NASCOUR stood at
-- the gate during his entrance in D4_casino_colo fn 11).
--
-- No game data here.

local M = {}
M.ENABLED = true
M.CLIP_PENDING = true -- colift1: setup clips (native 51) of rows not yet standing are kept for them
M.STEP_Z = 25.0
M.riders = setmetatable({}, { __mode = "k" })
M.pending = {}
M.stats = { rides = 0, places = 0, updates = 0, missing = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function bit(v, b) return math.floor(v / b) % 2 == 1 end

-- the world position of joint j (1-based) of a prop actor at its current pose
function M.jointPos(act, j)
  local mesh = act and act.m and act.m.mesh
  if not (mesh and mesh.skin) then return nil end
  mesh:setPose(act.clip, act.frame)
  local sk = mesh.skin.skeleton
  local w = sk and sk.world and sk.world[j]
  if not w then return nil end
  local W = act:world()
  local x, y, z = w[4], w[8], w[12]
  return W[1] * x + W[2] * y + W[3] * z + W[4], W[5] * x + W[6] * y + W[7] * z + W[8], W[9] * x + W[10] * y + W[11] * z + W[12]
end

local function doorOf(f, id)
  local okT, t = pcall(function() return require("src.colosseum.field.Door23").table(f) end)
  local row = okT and t and t[id]
  local d = f.props and f.props.doors and f.props.doors[id]
  return row, d and d.a
end

function M.install(scripts, t)
  if not M.ENABLED then return end
  local okP, PA = pcall(require, "src.colosseum.models.PropAnim")
  local okF, FP = pcall(require, "src.colosseum.field.FieldProps")
  if not (okP and okF and PA.n97) then return end
  pcall(function() require("src.colosseum.field.LiftStep1").install(M) end) -- fix-plus 1: a lift's waiting row unseen, the step out walked (field/LiftStep1)
  if not PA._colo45 then
    PA._colo45 = true
    local oN = PA.n97
    PA.n97 = function(f, a, log)
      local res, wait = oN(f, a, log)
      local ok, e = pcall(M.character, f, a, res, wait)
      if not ok then M.lastError = e end
      return res, wait
    end
    local oUpdate = FP.update
    FP.update = function(self, dt, ...)
      local r = oUpdate(self, dt, ...)
      pcall(M.update, self.f, dt)
      return r
    end
  end
  -- a script placement / walk of a rider ends its ride (natives 59 / 61)
  if t and not (t._colo45) then
    t._colo45 = true
    local cut = scripts and scripts.cut
    M.pathPending = {}
    -- paths (72 / 73 / 74) given to a row the same frame it is shown (native 50 then 59 / 72..74 before the
    -- field places the shown rows): the row has no actor yet, so the port dropped the path (NASCOUR stood at
    -- the gate in fn 11). They are kept and handed to the row's actor once it stands (Colo45.update).
    local function rowOf(a) local who, _, row = cut:who(a[2], a[3]); return who, row end
    local o72, o73, o74 = t[72], t[73], t[74]
    if o72 and o73 and o74 then
      t[72] = function(vm, th, a, recv)
        local who, row = rowOf(a)
        if not who and row then M.pathPending[row] = { pts = {} } end
        return o72(vm, th, a, recv)
      end
      t[73] = function(vm, th, a, recv)
        local who, row = rowOf(a)
        local p = row and M.pathPending[row]
        if not who and p then p.pts[#p.pts + 1] = { x = num(a[4]), y = num(a[5]), z = num(a[6]) } end
        return o73(vm, th, a, recv)
      end
      t[74] = function(vm, th, a, recv)
        local who, row = rowOf(a)
        local p = row and M.pathPending[row]
        if not who and p and #p.pts > 0 then p.go = true; M.stats.pathsHeld = (M.stats.pathsHeld or 0) + 1 end
        return o74(vm, th, a, recv)
      end
    end
    -- colift1 (user bug 2026-12-28: "at the top of the mirror b hideout after defeating the two trainers Silva is
    -- already standing"): a clip given to a row before the field places it (the room's SETUP: M2_building_4F fn 2,
    -- native 51 (row 3, clip 6, loop) = Silva down, hurt) was dropped like the paths above - the row stood up in its
    -- idle clip. Kept and played once the row stands (Colo45.update), for this room only.
    local o51 = t[51]
    if o51 and M.CLIP_PENDING then
      t[51] = function(vm, th, a, recv)
        local who, row = rowOf(a)
        if not who and row then
          M.clipPending = M.clipPending or {}
          M.clipPending[row] = { clip = num(a[4]), loop = num(a[6]) ~= 0, rec = cut and cut.f and cut.f.rec }
        elseif who and row and M.clipPending then M.clipPending[row] = nil end
        return o51(vm, th, a, recv)
      end
    end
    for _, n in ipairs({ 59, 61 }) do
      local o = t[n]
      if o then t[n] = function(vm, th, a, recv)
        local who = cut and cut:who(a[2], a[3])
        if who then M.riders[who] = nil end
        return o(vm, th, a, recv)
      end end
    end
  end
end

function M.character(f, a, res, wait)
  if res ~= 0 then return end
  local id, mode = num(a[3]), num(a[4]) % 0x10000
  local cut = f.scripts and f.scripts.cut
  local who = cut and cut:who(a[5], a[6])
  if not who then return end
  local row, act = doorOf(f, id)
  if not (row and act and row.joint) then M.stats.missing = M.stats.missing + 1; return end
  local j = row.joint + 1
  local m = mode % 0x80
  if m == 1 or m == 2 then
    -- after the open clip: off any set, placed at the joint (mode 2: 25 further along z)
    local c = act.clip
    local frames = c and math.max(0, (c.frames or 1) - 1) or 0
    M.pending[#M.pending + 1] = { who = who, act = act, joint = j, step = m == 2, clip = c, frames = frames }
  elseif bit(mode, 0x20) then
    M.riders[who] = { act = act, joint = j }
    M.stats.rides = M.stats.rides + 1
  end
end

function M.update(f, dt)
  for row, p in pairs(M.clipPending or {}) do -- colift1: a setup clip handed to the row once it stands
    if p.rec ~= (f and f.rec) then M.clipPending[row] = nil
    else
      for _, n in ipairs(f and f.npcs or {}) do
        if n.row == row then
          local cut = f.scripts and f.scripts.cut
          if cut and cut.playClip then cut:playClip(n, p.clip, p.loop) end
          M.clipPending[row] = nil
          M.stats.clipsGiven = (M.stats.clipsGiven or 0) + 1
          break
        end
      end
    end
  end
  for row, p in pairs(M.pathPending or {}) do
    if p.go then
      for _, n in ipairs(f and f.npcs or {}) do
        if n.row == row then
          n.path, n.pathIx, n.move = p.pts, 1, nil
          M.pathPending[row] = nil
          M.stats.pathsGiven = (M.stats.pathsGiven or 0) + 1
          break
        end
      end
    end
  end
  for who, r in pairs(M.riders) do
    local x, y, z = M.jointPos(r.act, r.joint)
    if x then who.x, who.y, who.z = x, y, z; M.stats.updates = M.stats.updates + 1 end
  end
  for i = #M.pending, 1, -1 do
    local p = M.pending[i]
    -- the open clip has run to its end (or another clip took over)
    if p.act.clip ~= p.clip or p.act.frame >= p.frames then
      table.remove(M.pending, i)
      M.riders[p.who] = nil
      local x, y, z = M.jointPos(p.act, p.joint)
      if x then
        if p.step then z = z + M.STEP_Z end
        p.who.x, p.who.y, p.who.z = x, y, z
        M.stats.places = M.stats.places + 1
      end
    end
  end
end

return M
