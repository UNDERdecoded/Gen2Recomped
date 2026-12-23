-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE POKeMON CENTER HEAL, IN THE GAME'S ORDER (round 13). No game data here.
--
-- talk_104_pc_f (D2_pc_1F and the other centres) says 50401 / 50402 (yes / no: 35.73), then
-- 35.101 (nurse, machine, joints, clips) - start.dol 0x801C4A00 copies the two script arrays
-- (6 + 7 values) and calls 0x801CF474, which, read:
--   1. the nurse turns to the machine (0x8029BEA8) and takes motion 1 (0x8029D080);
--   2. the field song fades out (0x8018326C, Xd13Import heal.fadeOutMs), the old song kept;
--   3. one ball model per party member, made from the member's ball (the item id -> the ball
--      table -> a people_archive model: Xd13Import heal.balls), each in turn: the member is healed
--      (0x8013F594 on the party slot), the ball is put on the machine's joint joints[i]
--      (0x800FC918 -> its world position), shown, its sound (heal.ballSound) and
--      heal.ballWait seconds;
--   4. the machine's clip clips[i] for each member (0x801C960C) - the last one stands: the clip of
--      "n balls" - then the jingle (heal.jingle, 0x80183334), and the code waits while the
--      machine's clip plays (0x800F334C);
--   5. the machine's clip clips[7] (+0x18) from frame 0 looping; the balls hidden and freed;
--      heal.endWait seconds; the song back (0x80183210, heal.fadeInMs);
--   6. the nurse turns back and takes motion 1 again.
-- Then the script's 43.34 test picks 50407 / 50403 and 50404 closes.
-- The machine argument is a room object id: its low half 0x1000 + k is the room model's set
-- k + 1 (the door table's model field the same way: XdImport.doorRows).
-- The lines come from start.dol's own message tables (Xd13Import.texts), which the room tables
-- lack: XS:text falls back to them.
-- RECONSTRUCTED: the nurse's motion 1 is not mapped to a clip (she turns only); the ball sound
-- and the jingle play only when XdMusic has them as streams (MusyX effects are not ported:
-- logged); the party heal restores HP, status and PP (Heal54's rule, the game's 0x8013F594 not
-- read past its call).

local M = { ON = true }
M.stats = { heals = 0, balls = 0, members = 0, machine = 0, jingle = 0 }

local function num(v) if v and type(v.v) == "number" then return v.v end return 0 end

-- (pure) the room object id -> the room model's set (1-based), or nil
function M.setOf(id)
  if type(id) ~= "number" then return nil end
  local part = id % 65536
  if part >= 0x1000 and part < 0x1100 then return part - 0x1000 + 1 end
  return nil
end

-- (pure) a script array's values from the TCOD bytes (ARRY: the entry's header at
-- section + 0x10 + offset {count, _, id, _}, then {type << 16, value} pairs)
function M.array(bytes, idx)
  if type(bytes) ~= "string" or type(idx) ~= "number" then return nil end
  local XD = require("src.xd.XdFormats")
  local C = require("src.xd.XdScriptCode")
  local t = XD.tcod(bytes)
  local ar = t and t.by and t.by.ARRY
  if not ar or idx < 0 or idx >= (ar.count or 0) then return nil end
  local at = C.u32(bytes, ar.offset + 0x20 + idx * 4)
  if not at then return nil end
  local h = ar.offset + 0x10 + at
  local n = C.u32(bytes, h)
  if not n or n > 256 then return nil end
  local out = {}
  for i = 0, n - 1 do
    local v = C.u32(bytes, h + 16 + i * 8 + 4)
    if not v then break end
    out[#out + 1] = v >= 2147483648 and v - 4294967296 or v
  end
  return out
end

-- (pure) the timeline of one heal: { t = seconds, kind, i } in order
function M.timeline(h, count)
  local out, t = {}, 0
  local bw = (h and h.ballWait) or 0.5
  out[#out + 1] = { t = 0, kind = "turn" }
  out[#out + 1] = { t = 0, kind = "fadeOut" }
  for i = 1, count do
    out[#out + 1] = { t = t, kind = "ball", i = i }
    t = t + bw
  end
  out[#out + 1] = { t = t, kind = "machine" }
  out[#out + 1] = { t = t, kind = "jingle" }
  out[#out + 1] = { t = t, kind = "waitMachine" }
  return out
end

local function heal(m)
  if type(m) ~= "table" then return end
  if m.max then m.hp = m.max end
  m.status = nil
  m.pp, m.ppFor = nil, nil
  M.stats.members = M.stats.members + 1
end

local function findMachine(f, set)
  for _, a in ipairs(f.props and f.props.list or {}) do
    if a.prop and a.prop.set == set then return a end
  end
  return nil
end

local function ballActor(f, name)
  if not (name and f.modelRec) then return nil end
  local rec = f:modelRec(name, "people_archive")
  if not rec then return nil end
  local A = require("src.colosseum.field.FieldActor")
  local ok, m = pcall(A.model, f, rec)
  if not (ok and m and m.mesh) then return nil end
  local a = A.new(m, nil, 0, 0, 0, 0)
  a.clip, a.frame = false, 0
  return a
end

local function face(a, x, z)
  if a and x then a.facing = math.deg(math.atan2(x - a.x, z - a.z)) end
end

function M.start(s, w, n, vm)
  local f = s.f
  local doc = require("src.xd.Xd13Import").load(f.cache)
  local h = doc and doc.heal or {}
  local nurse = s.actorOf and s:actorOf(n.recv)
  local bytes = vm and vm.bytes13
  local function arr(k) local v = n.top(k); return v and v.t == 7 and M.array(bytes, v.v) or {} end
  local id = num(n.top(1))
  w.joints, w.clips = arr(2), arr(3)
  w.machine = findMachine(f, M.setOf(id))
  w.party = {}
  for i, m in ipairs(s.state and s.state.party or {}) do if i <= 6 then w.party[#w.party + 1] = m end end
  w.h, w.nurse, w.t, w.step, w.balls = h, nurse, 0, 1, {}
  w.plan = M.timeline(h, #w.party)
  w.nurseFacing = nurse and nurse.facing
  w.song = s.song
  M.stats.heals = M.stats.heals + 1
  s:log(("35.101 heal: machine set %s %s, joints %d, clips %d, party %d, nurse %s"):format(tostring(M.setOf(id)),
    w.machine and "found" or "not in the room", #w.joints, #w.clips, #w.party, nurse and "yes" or "no"))
  if not w.machine then for _, m in ipairs(w.party) do heal(m) end; w.done = true end
end

local function event(s, w, e)
  local f = s.f
  local mach = w.machine
  local Music = require("src.xd.XdMusic")
  if e.kind == "turn" then
    if w.nurse and mach then face(w.nurse, mach.x, mach.z) end
  elseif e.kind == "fadeOut" then
    pcall(Music.fadeOut, (w.h.fadeOutMs or 500) / 1000)
  elseif e.kind == "ball" then
    local m = w.party[e.i]
    heal(m)
    local name = w.h.balls and (w.h.balls[m and m.ball or 4] or w.h.balls[4])
    local a = ballActor(f, name)
    local j = w.joints[e.i]
    if a and j and mach then
      local okJ, x, y, z = pcall(require("src.colosseum.field.Colo45").jointPos, mach, j + 1)
      if okJ and x then
        a.x, a.y, a.z = x, y, z
        f.props.list[#f.props.list + 1] = a
        w.balls[#w.balls + 1] = a
        M.stats.balls = M.stats.balls + 1
      end
    end
    s:log(("heal ball %d (%s) at joint %s, sound %s"):format(e.i, tostring(name), tostring(j), tostring(w.h.ballSound)))
    pcall(function() require("src.xd.Xd19Audio").play(f.cache, w.h.ballSound) end) -- xd19: the ball's sound (li r3 at 0x801CF604)
  elseif e.kind == "machine" then
    local k = w.clips[#w.party] -- the last of clips[1..n] stands (each set in the same frame)
    if mach and k and f.props then
      local A = require("src.colosseum.field.FieldActor")
      local c = A.clip(mach.m, k + 1)
      if c then mach.loop, mach.clip, mach.clipIx, mach.frame, mach.after, mach.state = nil, c, k + 1, 0, "lit", "lit13" end
      M.stats.machine = M.stats.machine + 1
    end
  elseif e.kind == "jingle" then
    local ok, played = pcall(Music.play, f.cache, w.h.jingle or -1)
    if ok and played then M.stats.jingle = M.stats.jingle + 1 end
    s:log(("heal jingle %s %s"):format(tostring(w.h.jingle), ok and played and "played" or "(not a stream: logged)"))
  end
end

-- the machine's clip has ended (FieldProps:update leaves a.state = a.after at its last frame)
local function machineDone(mach)
  if not (mach and mach.clip) then return true end
  return mach.state ~= "lit13"
end

function M.tick(s, w, dt)
  if w.done then return true end
  if w.lastFrame == s.frame then return false end -- once a frame (a talk thread is also in the list)
  w.lastFrame = s.frame
  w.t = w.t + (dt or 0)
  while w.step <= #w.plan and w.plan[w.step].t <= w.t do
    local e = w.plan[w.step]
    if e.kind == "waitMachine" then
      if not machineDone(w.machine) and w.t < (w.capT or 0) + 12 then w.capT = w.capT or w.t; return false end
      w.step = w.step + 1
      w.endAt = w.t + (w.h.endWait or 0.7)
      -- the idle clip (+0x18) looping; the balls off
      local mach = w.machine
      local k = w.clips[7]
      if mach and k then
        local A = require("src.colosseum.field.FieldActor")
        local c = A.clip(mach.m, k + 1)
        if c then mach.clip, mach.clipIx, mach.frame, mach.loop, mach.state = c, k + 1, 0, true, "loop" end
      end
      local list = s.f.props and s.f.props.list or {}
      for _, b in ipairs(w.balls) do for i = #list, 1, -1 do if list[i] == b then table.remove(list, i) end end end
      w.balls = {}
    else
      pcall(event, s, w, e)
      w.step = w.step + 1
    end
  end
  if w.step > #w.plan and w.t >= (w.endAt or 0) then
    if w.song then pcall(require("src.xd.XdMusic").play, s.f.cache, w.song) end
    if w.nurse and w.nurseFacing then w.nurse.facing = w.nurseFacing end
    s.state.dirty = true
    w.done = true
  end
  return w.done
end

function M.install(XS)
  if XS._xd13heal then return end
  XS._xd13heal = true
  local oText = XS.text
  XS.text = function(s, id)
    local t = oText(s, id)
    if t == nil and M.ON then
      if s.text13 == nil then
        local d = require("src.xd.Xd13Import").load(s.f.cache)
        s.text13 = d and d.text or false
      end
      t = s.text13 and s.text13[id] or nil
    end
    return t
  end
  -- the message box's lookup (FieldEvents:openText: room, common, then FightText72's): on an XD
  -- floor, start.dol's tables last
  local okF, FT = pcall(require, "src.colosseum.field.FightText72")
  if okF and FT.lookup and not FT._xd13 then
    FT._xd13 = true
    local oLook = FT.lookup
    FT.lookup = function(ev, id)
      local r = oLook(ev, id)
      local sc = ev and ev.f and ev.f.scripts
      if r == nil and M.ON and sc and getmetatable(sc) == XS then r = XS.text(sc, id) end
      return r
    end
  end
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    nat[35] = nat[35] or {}
    local o101 = nat[35][101]
    nat[35][101] = function(vm, th, n)
      if not M.ON then return o101 and o101(vm, th, n) or 0 end
      return s:wait(th, "heal13", function(w) M.start(s, w, n, s.vm or vm) end, function(w) return w.done end)
    end
    return nat
  end
  local oUpd = XS.update
  XS.update = function(s, dt)
    local r = oUpd(s, dt)
    for _, th in ipairs(s.vm and s.vm.threads or {}) do
      local w = th.xw
      if w and w.kind == "heal13" and not w.done then pcall(M.tick, s, w, dt) end
    end
    local tw = s.talk and s.talk.xw
    if tw and tw.kind == "heal13" and not tw.done then pcall(M.tick, s, tw, dt) end
    return r
  end
end

return M
