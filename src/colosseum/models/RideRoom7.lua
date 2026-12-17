-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- REALGAM'S RIDE ROOM, NATIVE 34'S QUEUED CALL, NATIVE 197'S RIDE KINDS (models round 7). No disc data here.
--
-- FROM CODE (start.dol + the scripts, read in the cache at run time):
--   * NATIVE 34 (0x8012BAD0) only STORES a script call (function ref + 4 arguments) at 0x80426BD0 +0x18C..+0x19C.
--     Native 31 (0x8012EBD4, the field-control poll every room's main loop calls each frame) runs it first when
--     one is stored (0x800F7434(ref, 4, a1..a4): the callee's locals 1..4) and clears it. So a script that calls
--     34 then 95 has the call run in the NEXT room, from that room's main loop: 0x0100xxxx = that room's own
--     function xxxx, 0x0596xxxx = the common script's.
--   * THE COMMON SCRIPT'S FUNCTION 12 (Realgam: every dome / tower door, 5 link rows per room) ends with native 34
--     (0x01000007, 163, room, code, entry) and native 95 (123, 0): every one of those doors goes through floor 123
--     (D4_out_2, the ride room) whose function 7 then plays the trip:
--       local 5 = code >> 16 minus 4378 (below 4405) or minus 4404 = the ride clip (22..26, 1..);
--       music 6 (clips <= 4, 7, 8) or 1131 the first time (global 34); 32; 114 (the ride set on); 42 (camera DAT
--       = the code: a file reference); a fade in (28 2, 0.5 s); 104 69 (sound 0x45);
--       native 197 (room, 163, clip, global[29 + global[2 + clip]] + 2) = a ride KIND 2..5 (below);
--       native 60 (Wes / Rui, 0, global[2 + clip] x 90, 0) their turn; wait 150 ticks; native 34 (common
--       function 7 = the lift arrival, (159, 0) for code 0x11311800, (158, 1) for 0x11321800); native 95 (room,
--       entry). Globals 2..28 / 29..32 are set by the room's function 9 (called by its function 1).
--   * NATIVE 197 (0x801C9B6C): kinds 2..5 go straight to 0x801C8E14: Wes (char 100) and Rui (101) ride the door
--     row's set joint (row +8) through 0x801845E4, with an offset (0x801860F8, x / y / z): kind 2 Wes (0, 0, 5),
--     Rui (0, 0, -5); 3 the reverse; 4 Wes (5, 0, 0), Rui (-5, 0, 0); 5 the reverse; Rui under script control
--     (0x80188AF4); then the set plays clip `mode` (the 3rd argument) from 0 at 0.5 a tick, loop mode 0.
--     Kinds 0 / 1 are the lift modes (models/LiftDoors: with Rui when he can reach the lift, else native 97).
-- THE PORT before this: Round 41 / 42 warped a dome / tower door straight to its target room; the ride room and
-- its function 7 never ran (no ride, no ride camera), native 34 / 197 were not handled.
-- RECONSTRUCTED: the riders' offsets and turn are applied in world axes (the joint's rotation is not added; the
-- set's joints are not rotated in the rides seen); a room without a native-31 main loop runs the queued call
-- after RUN_LATE seconds; native 114 hides / shows a set of a field room through the draw lists (the game's
-- 0x800E4014 object flag).
-- Installed from models/PropAnim (natives, the per-frame step) and models/LiftDoors (the Realgam links).

local M = {}
M.OFF = false
M.RIDE_FLOOR = 123
M.RIDE_DOOR = 163
M.COMMON = 0x0596
M.ROOM = 0x0100
M.FN_ARRIVE = 7       -- the common script's lift arrival
M.RUN_LATE = 2.0      -- seconds: a queued call in a room whose main loop never polls native 31
M.OFFS = { [2] = { 0, 5, 0, -5 }, [3] = { 0, -5, 0, 5 }, [4] = { 5, 0, -5, 0 }, [5] = { -5, 0, 5, 0 } } -- Wes dx, dz, Rui dx, dz
M.stats = { queued = 0, ran = 0, late = 0, rides = 0, n197 = 0, n114 = 0, arrivals = 0, routed = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function PA() return require("src.colosseum.models.PropAnim") end
local function LD() return require("src.colosseum.models.LiftDoors") end

-- the room archive whose floor id is rid (nil when not in the cache)
function M.roomByRid(f, rid)
  for _, rec in ipairs(f and f.rooms or {}) do
    if rec.field and rec.field.rid == rid and (rec.name == nil or rec.name == rec.archive) then return rec.archive end
  end
end

-- ---- the queued call (native 34) ---------------------------------------------------------------------------
-- ref = 0x0100xxxx / 0x0596xxxx, args = { a1, a2, a3, a4 }
function M.queue(ref, args, why, room)
  M.stats.queued = M.stats.queued + 1
  local hi, fn = math.floor(ref / 65536), ref % 65536
  if hi == M.COMMON then fn = fn % 256 end -- the common script's refs read 0x059601xx (function xx)
  if hi == M.COMMON and fn == M.FN_ARRIVE then
    -- the common lift arrival: function 7 rides the target lift right after native 95's room change; the port plays
    -- it at that change (models/LiftDoors' arrival hook runs when the new room is loaded, before its main loop)
    LD().pendArrival(num(args and args[1]), num(args and args[2]))
    M.stats.arrivals = M.stats.arrivals + 1
    M.last = { ref = ref, args = args, why = why }
    return
  end
  M.pending = { ref = ref, args = args or {}, why = why, t = 0, room = room }
end

-- may native 31 run the queued call now? (not during a room change; in the room it was queued in only when no
-- room change followed the queueing)
local function due(f)
  local q = M.pending
  if not q or not f or (f.events and f.events.phase) then return false end
  local here = f.rec and f.rec.archive
  return here ~= q.room or q.t >= 0.1
end

-- run the queued call (native 31's first step); true when one ran
function M.runPending(f, scripts)
  local q = M.pending
  if not q or not f then return false end
  M.pending = nil
  local hi, fn = math.floor(q.ref / 65536), q.ref % 65536
  local a = q.args
  if hi == M.ROOM and scripts and scripts.vm then
    local vm = scripts.vm
    if (vm.h.funcs[fn] or 0) < 0x18 then return false end
    vm:spawn(fn, { [0] = scripts.ROOM or 0, [1] = a[1] or 0, [2] = a[2] or 0, [3] = a[3] or 0, [4] = a[4] or 0 }, { tag = "call34" })
  else
    if scripts and scripts.log then scripts:log(("native 34: call 0x%X not run (not the room's / the lift arrival)"):format(q.ref)) end
    return false
  end
  M.stats.ran = M.stats.ran + 1
  M.last = { ref = q.ref, args = a, room = f.rec and f.rec.archive }
  return true
end

-- ---- a Realgam door (common function 12) through the ride room ---------------------------------------------
-- link p = { room id, entry, lift id, code }; true when the warp to the ride room started
function M.viaRideRoom(E, k, p, startWarp)
  if M.OFF or type(p) ~= "table" then return false end
  local f = E.f
  local ride = M.roomByRid(f, M.RIDE_FLOOR)
  if not ride or not M.roomByRid(f, num(p[1])) then return false end
  -- function 12: native 34 (0x01000007, 163, room, code, entry), native 95 (123, 0)
  M.queue(M.ROOM * 65536 + 7, { M.RIDE_DOOR, num(p[1]), num(p[4]), num(p[2]) }, "fn12", f.rec and f.rec.archive)
  M.stats.routed = M.stats.routed + 1
  startWarp(E, { k = "warp", to = ride, e = 1, t = k and k.t or -1 })
  if not E.phase then M.pending = nil; return false end
  return true
end

-- ---- the riders --------------------------------------------------------------------------------------------
local function partner(f)
  local cut = f.scripts and f.scripts.cut
  if not (cut and f.partner) then return nil end
  local ok, on = pcall(cut.partnerShown, cut)
  return ok and on and f.partner or nil
end
M.partner = partner

function M.step(f, dt)
  local r = f and f._ride7
  if not r then return end
  if r.room ~= (f.rec and f.rec.archive) then f._ride7 = nil; return end
  local x, y, z = LD().jointPos(r.a, r.joint)
  if not x then return end
  local o = r.offs
  local p = f.player
  if p then p.x, p.y, p.z = x + o[1], y, z + o[2] end
  local pa = partner(f)
  if pa then pa.x, pa.y, pa.z = x + o[3], y, z + o[4]; pa.move, pa.path = nil, nil end
end

function M.riding(f) return f and f._ride7 ~= nil end

-- native 197 kinds 2..5 (0x801C8E14)
function M.n197ride(f, door, clip, kind, log)
  local P = f.props
  local d = P and P.doors and P.doors[door]
  local a = d and d.a
  local row = a and a.doorRow
  if not row then
    if log then log(("native 197 door %d kind %d: no set in this room"):format(door, kind)) end
    return -1
  end
  LD().guardFollow()
  f._ride7 = { a = a, joint = row.joint or 0, offs = M.OFFS[kind], room = f.rec and f.rec.archive, door = door, clip = clip }
  local p = f.player
  if p then p.move, p.path = nil, nil; pcall(p.setRole, p, "idle") end
  local pa = partner(f)
  if pa then pcall(pa.setRole, pa, "idle") end
  if clip >= 0 then PA().hold(a, clip, false) end
  M.step(f, 0)
  M.stats.rides = M.stats.rides + 1
  return 0
end

-- ---- natives -----------------------------------------------------------------------------------------------
-- object id (file << 16 | 0x1000 | k) -> the room's actor of set k + 1
local function setActor(P, ref)
  local low = num(ref) % 0x10000
  if low < 0x1000 or low >= 0x2000 then return nil end
  local k = low - 0x1000 + 1
  for _, a in ipairs(P.list or {}) do if a.prop and a.prop.set == k then return a end end
  for _, a in ipairs(P.ambient or {}) do if a.ambSet == k then return a end end
  return nil
end

function M.natives(P, t, log)
  local f = P.f
  local H = require("src.colosseum.ScriptNatives").HANDLED
  local function h(n, fn) t[n] = fn; H[n] = true end
  local o31, o197, o114, o34 = t[31], t[197], t[114], t[34]
  h(34, function(vm, th, a, recv)
    if M.OFF then return o34 and o34(vm, th, a, recv) or 0 end
    M.queue(num(a[2]), { a[3], a[4], a[5], a[6] }, "script", f.rec and f.rec.archive)
    return 0
  end)
  h(31, function(vm, th, a, recv)
    if not M.OFF and due(f) then
      local ok, e = pcall(M.runPending, f, f.scripts)
      if not ok then M.stats.lastError = e end
    end
    if o31 then return o31(vm, th, a, recv) end
    return 0
  end)
  h(197, function(vm, th, a, recv)
    M.stats.n197 = M.stats.n197 + 1
    local kind = num(a[5]) % 256
    if not M.OFF and kind >= 2 and kind <= 5 then
      local ok, r = pcall(M.n197ride, f, num(a[3]), num(a[4]), kind, log)
      if not ok then M.stats.lastError = r; return -1 end
      return r
    end
    -- kinds 0 / 1 outside the lift links: the no-partner path is native 97 itself (0x80116470 (.., 0, 100))
    local n97 = t[97]
    if n97 then return n97(vm, th, { 97, a[2], a[3], a[4], 0, 100 }, recv) end
    if o197 then return o197(vm, th, a, recv) end
    return 0
  end)
  if o114 == nil then
    h(114, function(_, _, a)
      M.stats.n114 = M.stats.n114 + 1
      local act = setActor(P, a[2])
      if act then act.hidden7 = num(a[3]) == 0 end
      return 0
    end)
  end
end

-- draw lists without the sets native 114 hid
function M.wrapDraw(P)
  if P._ride7draw then return end
  P._ride7draw = true
  local oDraw = P.draw
  P.draw = function(self, ...)
    local list, amb = self.list, self.ambient
    local hid
    for _, a in ipairs(list or {}) do if a.hidden7 then hid = true; break end end
    if not hid then for _, a in ipairs(amb or {}) do if a.hidden7 then hid = true; break end end end
    if not hid then return oDraw(self, ...) end
    local l2, a2 = {}, nil
    for _, a in ipairs(list or {}) do if not a.hidden7 then l2[#l2 + 1] = a end end
    if amb then a2 = {}; for _, a in ipairs(amb) do if not a.hidden7 then a2[#a2 + 1] = a end end end
    self.list, self.ambient = l2, a2
    local ok, r = pcall(oDraw, self, ...)
    self.list, self.ambient = list, amb
    if not ok then error(r, 0) end
    return r
  end
end

-- the per-frame part (FieldProps:update through models/PropAnim)
function M.update(P, dt)
  local f = P.f
  M.step(f, dt)
  local q = M.pending
  if q and f and f.events and not f.events.phase then
    q.t = q.t + dt
    if q.t >= M.RUN_LATE + 0.1 then
      M.stats.late = M.stats.late + 1
      pcall(M.runPending, f, f.scripts)
    end
  end
end

function M.hudLine()
  local s = M.stats
  return ("ride7 routed %d queued %d ran %d late %d rides %d n197 %d n114 %d arrivals %d"):format(s.routed, s.queued, s.ran,
    s.late, s.rides, s.n197, s.n114, s.arrivals)
end

return M
