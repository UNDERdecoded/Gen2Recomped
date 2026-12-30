-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-CUTSCENES-3 (-- xdcut3): FOUR MORE SCENE NATIVES. Installed from XdCut1.install (outermost of the
-- field natives). Env XDCUT3=0 = all off (the natives return 0, as unmodelled); per part XDCUT3SET / XDCUT3SLOW /
-- XDCUT3MARK / XDCUT3COLL = 0.
-- FROM CODE (start.dol USA; character objects 0x1B0 bytes):
--   * 35.90 () = 0x8029B73C: the character's clip set +0x164..+0x174 = { 3, 5, 8, 4, 7 } (idle, walk, run, and the
--     two 5-frame start / stop clips) = the DEFAULT set; 35.89 (array) = 0x8029B7B4: the same five words from an
--     ARRY (class 7: elements 0..4, set with 7.17 just before - M5_out kidnap_location: { 3, 75, 75, 77, 77 }).
--     Both then 0x8029B838: a clip the model lacks -> -1 (walk / run / starts; idle not checked), and 0x8029B8DC:
--     +0x20 walk / +0x24 run speeds again from the new walk / run clips' lengths (XdWalk1's rule).
--     PORT: a custom set gives the actor its own row view (a.crow over the table row, slots = the set), which
--     FieldActor.roleClip and XdWalk1.speedsOf already read; 35.90 puts the table row back (its slots are the
--     same 3 / 5 / 8, with the import's idle fix). The clip in play is re-picked when it is idle / walk / run.
--   * 35.91 () = 0x8029AAE8: +0x15D = 1; 35.92 () = 0x8029AAAC: +0x15D = 0 (0x8029E818, the character's init,
--     sets 1). The mover 0x8029C194 (0x8029C39C): with +0x15D on and no route (+0x140 == 0), a walk-to target
--     closer than r13-0x7770 = 1.0 (x 2.0 r2-0x4600 when running, +0x15C) scales the frame's step by
--     0x8029BBB0 = clamp(distance / threshold, 0, 1), but never below r2-0x458C = 0.001 x the frame (min step);
--     it arrives once the distance is under the step. = the ARRIVAL EASE (the last unit is crept in over about
--     half a second); 35.92 turns it off (the walker arrives at full speed).
--   * 35.61 (int) = 0x80298C08: spawns a temporary character (0x801C97F0, 45.16's spawn) from model id 0x0EBB0400 =
--     field_common's entry 0x0EBB `bikkuri00` (the "!" mark; 35.60 places the same model by height), links it to
--     the character's HEAD joint (0x80296FA0: row +0x01, < 0 -> joint 0) through 0x802994E8 -> 0x800F8110 (mode 7),
--     sets its flag 0x2000 and plays its clip. The int (0 x75 / 1 x30 in the scripts) is not read.
--   * 46.16 (i, on) = class 46's case 16 (0x801BA23C) -> 0x801C8274 -> 0x80117C34: bit 0 of +0x24 of row i of the
--     field's 0x28-byte state list at 0x80445C20 (cleared = on, set = off). Those rows parallel the room
--     COLLISION's object table (0x80117EE0's list = the .ccd objects, 0x40 bytes: parts at +0x24.. ; the mover's
--     0x8011BE34 skips a row whose bit is set). = room collision object i on / off (M5_out preprocess turns 10..14
--     off before story 90; elevators, gates, the falling box). (XD-CUTSCENES-2's "46.16 = temporary character"
--     read class 45's table: 0x801BA334 is class 45, 46 is 0x801BA204 - the class switch at 0x8040BC5C.)
--   * 35.56 (bool) = 0x802A388C: +0x28 live speed = +0x20 the WALK speed whatever the bool; +0x54 = 3 (bool) / 2.
--     The route step 0x8029A0C8: a waypoint is passed within r2-0x4608 = 5.0; at the end of the list mode 3 starts
--     it again (0x8029A27C: index 0 = a LOOPED route, a patrol) and mode 2 eases in and stops (0x8029A19C; then
--     +0x54 = 0). Xd10Field / Xd20Story read the bool as RUN (speedK 2): PORT (XDCUT3PATH=0 = before): walk speed,
--     and the bool loops the route until the character gets another move.
--   * USER BUG (2026-12-25, "the Dr. Krane cutscene: the back of the vehicle loops opening and closing"): M5_out's
--     `truck` (row 141 in agent_battle; standing in kidnap_location, which never gives it a clip) has clips 75..78
--     (60 / 60 / 59 / 59 frames, the rear door) and an EMPTY clip 3. The default set's idle is clip 3 (0x8029B760,
--     not checked by 0x8029B838), so the game shows no idle motion on it; 35.17 (clip, frame, loop) plays the door
--     clips, the third argument the model's +0x90 loop mode (0x800F3770; 0x800F551C: 1 = wrap, 0 = hold the end).
--     The import's idle rule (XdImport.idleSlot: clip 3 empty -> the longest 30+ frame clip) gave the truck clip 75
--     as a looping IDLE: the door opened and closed for ever. PORT (XDCUT3IDLE=0 = before): an XD row whose model's
--     clip 3 is empty (< 3 frames) has no idle clip (its pose held), unless the script plays one.
-- RECONSTRUCTED: the ease's 30 Hz steps are applied per frame time (the per-frame shrink (1 - v/thr) ^ (30 dt));
--   the "!" follows the head joint's POSITION only (mode 7 not read), faces the camera as 35.60's, and is removed
--   when its clip ends (the helper's own end is not read); a collision object off removes all of its parts
--   (floors too) from the port's collision until it is turned on again or the room reloads.
-- No game data here.

local M = { ON = os.getenv("XDCUT3") ~= "0" }
M.SET = M.ON and os.getenv("XDCUT3SET") ~= "0"
M.SLOW = M.ON and os.getenv("XDCUT3SLOW") ~= "0"
M.MARK = M.ON and os.getenv("XDCUT3MARK") ~= "0"
M.COLL = M.ON and os.getenv("XDCUT3COLL") ~= "0"
M.PATH = M.ON and os.getenv("XDCUT3PATH") ~= "0"
M.IDLE = M.ON and os.getenv("XDCUT3IDLE") ~= "0"
M.IDLE_CLIP = 3 -- CODE 0x8029B760: the default set's idle (0-based)
M.FACE4 = M.ON and os.getenv("XDCUT4FACE") ~= "0" -- xdcut4: the "!" faces the camera it is drawn with (0 = the field camera's yaw, before)
M.MARK_PIVOT = 16 -- xdcut4: MEASURED, bikkuri00's joints 2 / 3 sit at (0, 16, 0) and scale about it

-- (pure) the idle clip (1-based) of an XD row's model, false = none (the model's clip 3 is empty), nil = not ours
function M.idleOf(m, row)
  if not (M.IDLE and type(row) == "table" and row.xdRow and m and m.anims and not m.xdIdle8) then return nil end
  if row.set89 then return nil end -- a script's own set (35.89)
  local c = m.anims.clips[M.IDLE_CLIP + 1]
  local frames = type(c) == "table" and (c.frames or 0) or 0
  if frames >= 3 then return nil end
  -- xdcut4: a field POKeMON's model (its pkx idle motion = clip 0 or 1, 30+ frames; M5_labo_1F's BLISSEY when
  -- Xd8Field.markIdles has not marked it) keeps the import's idle: the character set is a person's / an object's
  for k = 1, 2 do local c2 = m.anims.clips[k]; if type(c2) == "table" and (c2.frames or 0) >= 30 then return nil end end -- xdcut4
  return false
end
M.DEFAULT_SET = { 3, 5, 8, 4, 7 }       -- CODE 0x8029B760..0x8029B788
M.EASE_AT, M.EASE_RUN = 1.0, 2.0         -- CODE r13-0x7770 (initial), r2-0x4600
M.MIN_STEP = 0.001                       -- CODE r2-0x458C, units per 30 Hz frame
M.FPS = 30                               -- CODE (XdWalk1): the field's speeds are per 30 Hz frame
M.MARK_MODEL, M.MARK_ARCHIVE = "bikkuri00", "field_common" -- CODE model id 0x0EBB0400
M.stats = { set = 0, reset = 0, slowOn = 0, slowOff = 0, eased = 0, mark = 0, coll = 0, collApplied = 0, path = 0, loops = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function argN(n, k)
  local v = n and n.top and n.top(k)
  return v and type(v.v) == "number" and v.v or 0
end

-- ---- 35.89 / 35.90: the clip set -------------------------------------------------------------
-- (pure) the five words of an ARRY (elements 0..4; unset = 0, as the port's ARRY rows start)
function M.setOf(arr)
  local t = {}
  for i = 0, 4 do t[i + 1] = math.floor(num(arr and arr[i])) end
  return t
end

-- (pure) 0x8029B838: a clip index the model lacks -> -1 (idle, word 1, is not checked)
function M.check(set, clips)
  local out = {}
  for i = 1, 5 do
    local c = set[i]
    if i ~= 1 and (type(c) ~= "number" or c < 0 or not clips or c >= clips) then c = -1 end
    out[i] = c
  end
  return out
end

local function repick(a)
  if a.role == "idle" or a.role == "walk" or a.role == "run" then
    local r = a.role
    a.role = nil
    a:setRole(r)
  end
end

-- a custom set: the actor's own row view over its table row
function M.applySet(a, set)
  if not a then return false end
  local base = a.crow89 or a.crow
  if type(base) ~= "table" then return false end
  local clips = a.m and a.m.anims and #a.m.anims.clips or 0
  local s = M.check(set, clips)
  local view = setmetatable({ slots = { s[1], s[2], s[3] }, set89 = s }, { __index = base })
  a.crow89, a.crow = base, view
  if a.m then a.m.xdwalk1 = nil end -- XdWalk1 tags the model with the speeds it last worked out
  repick(a)
  M.stats.set = M.stats.set + 1
  return true
end

function M.resetSet(a)
  if not a then return false end
  if a.crow89 then a.crow, a.crow89 = a.crow89, nil end
  if a.m then a.m.xdwalk1 = nil end
  repick(a)
  M.stats.reset = M.stats.reset + 1
  return true
end

-- ---- 35.91 / 35.92: the arrival ease ---------------------------------------------------------
-- (pure) this frame's step (units) for a walker `d` from its target at v30 units a 30 Hz frame, eased or not
function M.easeStep(d, v30, dt, running, on)
  local full = v30 * M.FPS * dt
  if not on then return full end
  local thr = M.EASE_AT * (running and M.EASE_RUN or 1)
  if d >= thr or thr <= 0 then return full end
  local k = math.max(0, math.min(1, v30 / thr))
  local step = d * (1 - (1 - k) ^ (M.FPS * dt))
  return math.max(step, M.MIN_STEP * M.FPS * dt)
end

function M.wrapSpeed(C)
  if C._xdcut3 or not C.speed44 then return end
  C._xdcut3 = true
  local oM = C.moveActor
  if oM then C.moveActor = function(self, a, dt, ...) M.dt = dt; return oM(self, a, dt, ...) end end -- the step's own frame time
  local o = C.speed44
  C.speed44 = function(a, k)
    local res = o(a, k)
    if not (M.SLOW and res and res.v and a and a.move and not a.path and a.slow15D ~= false and a.xd22) then return res end
    local dt = M.dt or (1 / 60)
    local dx, dz = num(a.move.x) - num(a.x), num(a.move.z) - num(a.z)
    local d = math.sqrt(dx * dx + dz * dz)
    local v30 = res.v / M.FPS
    local thr = M.EASE_AT * (res.role == "run" and M.EASE_RUN or 1)
    if d >= thr or dt <= 0 then return res end
    local step = M.easeStep(d, v30, dt, res.role == "run", true)
    local out = {}
    for kk, vv in pairs(res) do out[kk] = vv end
    out.v = step / dt
    M.stats.eased = M.stats.eased + 1
    return out
  end
end

-- ---- 35.61: the "!" on the head --------------------------------------------------------------
function M.mark(s, a)
  local f = s.f
  if not (a and f and f.modelRec and f.props and f.props.list) then return false end
  local rec = f:modelRec(M.MARK_MODEL, M.MARK_ARCHIVE)
  if not rec then return false end
  local A = require("src.colosseum.field.FieldActor")
  local ok, m = pcall(A.model, f, rec)
  if not (ok and m and m.mesh) then return false end
  local e = A.new(m, nil, a.x, num(a.y) + (a.height or 17) * 0.9, a.z, f.camYaw and math.deg(f.camYaw) or 0)
  local c = A.clip(m, 1)
  if c then e.clip, e.clipIx, e.frame = c, 1, 0 else e.clip, e.frame = false, 0 end
  e.mark61 = { a = a, t = (c and math.max(1, c.frames or 1) or M.FPS) / M.FPS }
  f.props.list[#f.props.list + 1] = e
  s.marks61 = s.marks61 or {}
  s.marks61[#s.marks61 + 1] = e
  M.stats.mark = M.stats.mark + 1
  return true
end

-- the head joint's world position of an actor just drawn (its skeleton holds its pose)
function M.headWorld(a)
  local mesh = a and a.m and a.m.mesh
  local sk = mesh and mesh.skin and mesh.skin.skeleton
  if not (sk and sk.world) then return nil end
  local crow = type(a.crow) == "table" and a.crow or nil
  local j
  if crow and type(crow.head) == "number" then j = math.max(0, crow.head) -- CODE 0x80296FA0: < 0 -> joint 0
  else
    local okC, C2 = pcall(require, "src.xd.XdCut2")
    local h = okC and C2.FIT and sk.head2 ~= nil and sk.head2 or (okC and C2.fitHead(sk))
    if okC and sk.head2 == nil and h ~= nil then sk.head2 = h end
    j = h and h.j
  end
  local w = j and sk.world[j + 1]
  if not w then return nil end
  local W = a:world()
  local x, y, z = w[4], w[8], w[12]
  return W[1] * x + W[2] * y + W[3] * z + W[4], W[5] * x + W[6] * y + W[7] * z + W[8], W[9] * x + W[10] * y + W[11] * z + W[12]
end

function M.tickMarks(s, dt)
  local list = s.marks61
  if not list then return end
  local f = s.f
  local props = f and f.props and f.props.list or {}
  for i = #list, 1, -1 do
    local e = list[i]
    local mk = e.mark61
    mk.t = mk.t - (dt or 0)
    local a = mk.a
    if mk.head then e.x, e.y, e.z = mk.head[1], mk.head[2], mk.head[3]
    elseif a then e.x, e.y, e.z = a.x, num(a.y) + (a.height or 17) * 0.9, a.z end
    if f and f.camYaw then e.facing = math.deg(f.camYaw) end
    if e.clip then e.frame = math.min((e.frame or 0) + (dt or 0) * M.FPS, math.max(0, (e.clip.frames or 1) - 1)) end
    if mk.t <= 0 then
      for k = #props, 1, -1 do if props[k] == e then table.remove(props, k) end end
      table.remove(list, i)
    end
  end
end

-- 35.56 (1): a looped route starts again at its first point when the walker reaches its last
function M.tickLoops(s)
  local f = s.f
  for _, a in ipairs(f and f.npcs or {}) do
    local lp = a.loop56
    if lp and not a.path and not a.move then
      a.path, a.pathIx, a.speedK, a.stallT = lp.pts, 1, 1, 0
      M.stats.loops = M.stats.loops + 1
    end
  end
end

-- ---- 46.16: room collision objects on / off --------------------------------------------------
-- (pure-ish) object index (0-based) -> { { slot, part }, ... } from a FieldCollision's build order
function M.objectParts(coll)
  if coll._obj46 then return coll._obj46 end
  local map, cnt = {}, {}
  local res = coll.decoded
  for oi, obj in ipairs(res and res.objects or {}) do
    local list = {}
    for slot = 1, 5 do
      if obj.parts and obj.parts[slot] then
        cnt[slot] = (cnt[slot] or 0) + 1
        list[#list + 1] = { slot = slot, k = cnt[slot] }
      end
    end
    map[oi - 1] = list
  end
  -- resolve the parts now (before any is taken out of the lists)
  for _, list in pairs(map) do
    for _, e in ipairs(list) do e.P = coll.slots and coll.slots[e.slot] and coll.slots[e.slot][e.k] end
  end
  coll._obj46 = map
  return map
end

function M.setObject(coll, i, on)
  if not (coll and coll.slots) then return false end
  local list = M.objectParts(coll)[i]
  if not list then return false end
  coll._off46 = coll._off46 or {}
  if (not on) == (coll._off46[i] == true) then return true end
  for _, e in ipairs(list) do
    local L = coll.slots[e.slot]
    if e.P and L then
      if on then L[#L + 1] = e.P
      else for k = #L, 1, -1 do if L[k] == e.P then table.remove(L, k) end end end
    end
  end
  coll._off46[i] = (not on) or nil
  M.stats.collApplied = M.stats.collApplied + 1
  return true
end

-- the script's wishes (kept for the room) onto the collision it has now
function M.applyColl(s)
  local want = s.coll46
  local coll = s.f and s.f.coll
  if not (want and coll) then return end
  for i, on in pairs(want) do pcall(M.setObject, coll, i, on) end
end

-- ---- natives ---------------------------------------------------------------------------------
function M.natives(s, nat)
  if not M.ON then return end
  nat[35] = nat[35] or {}
  local ch = nat[35]
  local function who(n) return s.actorOf and s:actorOf(n.recv) end
  if M.SET then
    ch[89] = function(_, _, n)
      local a = who(n)
      local r = n.top(1)
      local k = r and type(r.v) == "number" and r.v or 0
      local arr = s.arr6 and s.arr6[k]
      if a then pcall(M.applySet, a, M.setOf(arr)) end
      return a and 1 or 0
    end
    ch[90] = function(_, _, n)
      local a = who(n)
      if a then pcall(M.resetSet, a) end
      return a and 1 or 0
    end
  end
  if M.SLOW then
    ch[91] = function(_, _, n) local a = who(n); if a then a.slow15D = true; M.stats.slowOn = M.stats.slowOn + 1 end; return 0 end
    ch[92] = function(_, _, n) local a = who(n); if a then a.slow15D = false; M.stats.slowOff = M.stats.slowOff + 1 end; return 0 end
  end
  if M.MARK then
    ch[61] = function(_, _, n)
      local a = who(n)
      if a then pcall(M.mark, s, a) end
      return 0
    end
  end
  if M.PATH and ch[56] then
    local o56 = ch[56]
    ch[56] = function(vm, th, n)
      local r = o56(vm, th, n)
      local a = who(n)
      if a and a.path then
        a.speedK = 1 -- CODE: +0x28 = +0x20 (walk) for either bool
        a.loop56 = argN(n, 1) ~= 0 and { pts = a.path } or nil
        M.stats.path = M.stats.path + 1
      end
      return r
    end
    for _, k in ipairs({ 36, 37, 38, 54 }) do -- another move (or a new list) ends a looped route
      local f = ch[k]
      if f then ch[k] = function(vm, th, n) local a = who(n); if a then a.loop56 = nil end; return f(vm, th, n) end end
    end
  end
  if M.COLL then
    nat[46] = nat[46] or {}
    nat[46][16] = function(_, _, n)
      local i = math.floor(argN(n, 1))
      if i >= 0 then
        s.coll46 = s.coll46 or {}
        s.coll46[i] = argN(n, 2) ~= 0
        M.stats.coll = M.stats.coll + 1
        pcall(M.applyColl, s)
      end
      return 0
    end
  end
end

function M.install(XS)
  if XS._xdcut3 then return end
  XS._xdcut3 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oU = XS.update
  XS.update = function(s, dt)
    local r = oU(s, dt)
    if M.ON then pcall(M.tickMarks, s, dt); pcall(M.applyColl, s); if M.PATH then pcall(M.tickLoops, s) end end
    return r
  end
  local oL = XS.loadRoom
  XS.loadRoom = function(s, rec)
    s.coll46, s.marks61 = nil, nil -- the room's state list starts again (a new floor)
    return oL(s, rec)
  end
  -- the "!" follows the head: its position read when the character is drawn (its pose is set then)
  local FA = require("src.colosseum.field.FieldActor")
  if not FA._xdcut3 then
    FA._xdcut3 = true
    local oRole = FA.roleClip
    FA.roleClip = function(m, row, role) -- the truck's door: no looping idle from a model whose clip 3 is empty
      if role == "idle" and M.idleOf(m, row) == false then M.stats.noIdle = (M.stats.noIdle or 0) + 1; return nil end
      return oRole(m, row, role)
    end
    local oDraw = FA.draw
    FA.draw = function(self, vp, view, ...)
      -- xdcut4: the "!" (bikkuri00) is a FLAT card (bounds z -0.0009..0.0005, 15.6..19.4 up): turned to the field
      -- camera's yaw it was edge-on to a scene camera (35.61 / 35.60 marks never seen on film). It faces the camera
      -- it is drawn with (the game's billboard joint): +z toward the eye, the view's third row (lookAt's back axis)
      if (self.mark61 or self.bb4) and type(view) == "table" and M.FACE4 then
        local zx, zz = view[9] or 0, view[11] or 0
        if zx * zx + zz * zz > 1e-8 then self.facing = math.deg(math.atan2(zx, zz)) end
      end
      -- xdcut4 (MEASURED, kit xdcut1 d4 / d5): posed by its 24-frame clip the card drew NOTHING (any frame), in its bind
      -- pose it shows. The clip's useful part is the pop-in (joints 2 / 3 scale 0 -> 1 by frame 8, about (0, 16, 0)):
      -- drawn in the bind pose, scaled by joint 2's clip scale about that point, facing as above. RECONSTRUCTED: which
      -- other channel of the clip hid it (a rotation / the game's billboard joint flag) is not read
      local c4, y4
      if (self.mark61 or self.bb4) and self.clip and M.FACE4 then
        local sk = self.m and self.m.mesh and self.m.mesh.skin and self.m.mesh.skin.skeleton
        local s = 1
        if sk and sk.n >= 2 then
          local okP = pcall(sk.pose, sk, self.clip, self.frame or 0)
          local w = okP and sk.world[2]
          if w then s = math.max(0, math.min(1.5, math.sqrt(w[1] ^ 2 + w[5] ^ 2 + w[9] ^ 2))) end
        end
        local r0 = math.rad(self.facing or 0)
        local c, sn = math.cos(r0) * s, math.sin(r0) * s
        self.rot39 = { c, 0, sn, 0, s, 0, -sn, 0, c }
        c4, y4 = self.clip, self.y
        self.clip = false
        self.y = (self.y or 0) + M.MARK_PIVOT * (1 - s)
      end
      local r = oDraw(self, vp, view, ...)
      if c4 then self.clip, self.y, self.rot39 = c4, y4, nil end -- xdcut4
      local list = M.MARK and M.live
      if list then
        for _, e in ipairs(list) do
          local mk = e.mark61
          if mk and mk.a == self then
            local ok, x, y, z = pcall(M.headWorld, self)
            if ok and x then mk.head = { x, y, z } end
          end
        end
      end
      return r
    end
  end
  local oT = M.tickMarks
  M.tickMarks = function(s, dt) M.live = s.marks61; return oT(s, dt) end
  pcall(function()
    local P = require("src.colosseum.field.Path44")
    P.install()
    M.wrapSpeed(require("src.colosseum.field.FieldCutscene"))
  end)
end

function M.hudLine()
  local t = M.stats
  return ("xdcut3: set %d reset %d slow on %d off %d eased %d mark %d coll %d (%d applied) path %d loops %d no-idle %d"):format(t.set, t.reset, t.slowOn, t.slowOff, t.eased, t.mark, t.coll, t.collApplied, t.path, t.loops, t.noIdle or 0)
end

return M
