-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RANGER round 1 (COLOSSEUM_PLUS.md 49): the RANGER CALL in the field.
--
-- hm/HmObstacles' obstacle script asks M.offer when no party POKeMON can use the obstacle's field move (one anchored
-- line, "-- ranger1"). With the call unlocked (ranger/RangerCalls), the prompt offers it (YES / NO: the game's own
-- box - A / B, Enter / Esc, touch): Wes sends up the RANGER SIGNAL (a green flare over him), the ranger's partner
-- POKeMON (its disc model BY REFERENCE through hm/HmAnim) RUNS IN from behind Wes, does the work on the hit frame
-- (round 1: SMASH breaks the cracked rock - its item / wild roll as the HM does; HAUL puts the room's boulders in
-- push mode, as STRENGTH does) and runs off again. Locked: M.hint names the ranger spot once its quest is offered.
-- Nothing here touches the disc's data.

local Calls = require("src.colosseum.plus.ranger.RangerCalls")

local M = {}
M.ARRIVE_S = 0.55  -- s the partner runs in (HmAnim's hit is at 0.7 s)
M.LEAVE_AT = 1.05  -- s it turns and runs off
M.RUN_IN = 64      -- u behind Wes it starts from
M.R = { crack = 10, boulder = 11 } -- the obstacle's radius it stands off from
M.stats = { offers = 0, calls = 0, declined = 0, hints = 0, smashed = 0, hauls = 0 }

local sin, cos, rad, deg = math.sin, math.cos, math.rad, math.deg

local function store(session) return session and session.store end

-- the call for an obstacle (or nil): built, and the kind is a call's
function M.callFor(o)
  local c = o and Calls.forKind(o.kind)
  if c and Calls.BUILT[c.id] then return c end
  return nil
end

local function ease(u) u = math.max(0, math.min(1, u)); return 1 - (1 - u) * (1 - u) end

-- the partner's run: in from behind Wes to his side, the work, then away (moves HmAnim's actor; no hook in HmAnim)
function M.run(p, f, a, o)
  local pl = f and f.player
  local act = a and a.actor
  if not (pl and act) then p.wait(1.5); return end
  local fr = rad(pl.facing or 0)
  local fx, fz = sin(fr), cos(fr)          -- Wes's forward
  local rx, rz = cos(fr), -sin(fr)         -- his right (HmAnim's side)
  local sx, sz = act.x, act.z              -- HmAnim's stand point (beside Wes) ...
  do -- ... moved up to the obstacle: on Wes's side of it, a step to his right (played a2: it struck from 16 u off)
    local dx, dz = pl.x - o.x, pl.z - o.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d > 1 then
      local k = math.min(d - 4, (M.R[o.kind] or 10) + 9)
      sx, sz = o.x + dx / d * k + rx * 9, o.z + dz / d * k + rz * 9
      -- played a3: beside a cliff the right-hand spot sat in the rock - take Wes's left when the walls push the right one
      local okW, qx, qz = pcall(function() return f.coll:pushWalls(sx, pl.y or 0, sz, 6, 17) end)
      if okW and qx and ((qx - sx) ^ 2 + (qz - sz) ^ 2) > 1 then sx, sz = sx - rx * 18, sz - rz * 18 end
    end
  end
  local bx, bz = sx - fx * M.RUN_IN - rx * 10, sz - fz * M.RUN_IN - rz * 10
  local workClip, workIx, workFrame = act.clip, act.clipIx, act.frame
  local function face(tx, tz, x, z) return deg(math.atan2(tx - x, tz - z)) end
  pcall(act.setRole, act, "walk")
  act.role = nil -- (so setRole can switch again)
  local t, n = 0, 0
  local turned, left = false, false
  while t < 1.5 and n < 400 do
    n = n + 1
    local dt = (love and love.timer and love.timer.getDelta and love.timer.getDelta()) or (1 / 60)
    t = (a.t or (t + dt))
    if t < M.ARRIVE_S then
      local u = ease(t / M.ARRIVE_S)
      act.x, act.z = bx + (sx - bx) * u, bz + (sz - bz) * u
      act.facing = face(sx, sz, bx, bz)
    elseif not turned then
      turned = true
      act.x, act.z = sx, sz
      act.facing = face(o.x, o.z, sx, sz)
      if workClip then act.clip, act.clipIx, act.frame = workClip, workIx, workFrame or 0 end
    end
    if t >= M.LEAVE_AT then
      if not left then left = true; pcall(act.setRole, act, "walk"); act.role = nil end
      local u = ease((t - M.LEAVE_AT) / (1.5 - M.LEAVE_AT))
      act.x, act.z = sx + (bx - sx) * u, sz + (bz - sz) * u
      act.facing = face(bx, bz, sx, sz)
    end
    p.wait(0)
    if not a.actor or (package.loaded["src.colosseum.plus.hm.HmAnim"] and package.loaded["src.colosseum.plus.hm.HmAnim"].cur ~= a) then break end
  end
end

-- offer the call (the obstacle script's `p`, the canUse result u). true = handled (called, or declined)
function M.offer(session, f, st, o, p, u, hmTitle)
  local c = M.callFor(o)
  if not c or not Calls.unlocked(store(session), c.id) then return false end
  M.stats.offers = M.stats.offers + 1
  local mon = c.partner
  if not p.yesno("ranger1.call_ask", { move = hmTitle or "?", mon = mon }) then M.stats.declined = M.stats.declined + 1; return true end
  M.stats.calls = M.stats.calls + 1
  p.say("ranger1.signal", { mon = mon })
  local Anim = require("src.colosseum.plus.hm.HmAnim")
  local Obs = require("src.colosseum.plus.hm.HmObstacles")
  if c.id == "ferry" then -- ranger3: FERRY - the partner comes up beside Wes (no run onto the pool's middle) and carries him (hm/HmSurf, the partner as the rider)
    Anim.start(f, Calls.partner(c), { o.x, o.y or 0, o.z }, "surf")
    M.flare(Anim.cur, f)
    p.wait(Anim.DURATION)
    Anim.stop()
    M.stats.ferries = (M.stats.ferries or 0) + 1
    require("src.colosseum.plus.hm.HmSurf").start(session, f, st, o, Calls.partner(c))
    p.say("ranger3.ferry_on", { mon = mon })
    return true
  end
  local a = Anim.start(f, Calls.partner(c), { o.x, o.y or 0, o.z }, (c.id == "spark" or c.id == "freeze" or c.id == "burn" or c.anim == "push") and "push" or "smash") -- ranger4: BURN too -- ranger3: SPARK / FREEZE = a push's dust + their own particles (no rock chips; HmAnim's flash pulse washes the screen)
  M.flare(a, f)
  -- the work on the hit frame
  local done = false
  local RO = require("src.colosseum.plus.ranger.RangerObstacles") -- ranger3
  local function work()
    if done then return end
    done = true
    if c.id == "smash" then Obs.smash(st, o); M.stats.smashed = M.stats.smashed + 1
    elseif c.id == "haul" then st.strength = true; M.stats.hauls = M.stats.hauls + 1
    elseif c.id == "spark" or c.id == "freeze" or c.id == "burn" then RO.complete(st, o, session); RO.burst(a, o); M.stats[c.id] = (M.stats[c.id] or 0) + 1 end -- ranger3 (ranger4: BURN)
  end
  -- the run, with the work at HmAnim's hit
  local wrapWait = p.wait
  local pw = { wait = function(s) if (a.t or 0) >= Anim.HIT_AT then work() end; wrapWait(s) end }
  M.run(pw, f, a, o)
  work()
  Anim.stop()
  if c.id == "smash" then
    p.say("ranger1.smash_done", { mon = mon })
    if o.def and o.def.item then p.giveItem(o.def.item, o.def.n or 1) end
    if o.def and o.def.wild and math.random() < (o.def.chance or 0.35) then p.wild(o.def.wild) end
  elseif c.id == "haul" then
    p.say("ranger1.haul_on", { mon = mon })
  elseif c.id == "spark" or c.id == "freeze" or c.id == "burn" then -- ranger3 (ranger4: BURN)
    RO.after(p, o, mon)
  end
  return true
end

-- ranger3: LIGHT in a dark room (HmObstacles.offerFlash, one anchored line): no party POKeMON can FLASH -> the call.
-- The partner runs up in front of Wes and lights the room as FLASH does (dk.lit, the circle opens to dk.flash).
function M.offerLight(session, f, st, p, u, hmTitle)
  local c = Calls.def("light")
  if not (c and Calls.BUILT.light and Calls.unlocked(store(session), "light")) then return false end
  local dk = st and st.dark
  if not dk or dk.lit then return false end
  M.stats.offers = M.stats.offers + 1
  local mon = c.partner
  if not p.yesno("ranger1.call_ask", { move = hmTitle or "FLASH", mon = mon }) then M.stats.declined = M.stats.declined + 1; return true end
  M.stats.calls = M.stats.calls + 1
  p.say("ranger1.signal", { mon = mon })
  local Anim = require("src.colosseum.plus.hm.HmAnim")
  local Obs = require("src.colosseum.plus.hm.HmObstacles")
  local pl = f.player
  local fr = math.rad(pl.facing or 0)
  local o = { kind = "light", x = pl.x + sin(fr) * 30, y = pl.y or 0, z = pl.z + cos(fr) * 30 }
  local a = Anim.start(f, Calls.partner(c), { pl.x, pl.y or 0, pl.z }, "flash")
  M.flare(a, f)
  local lit = false
  local function work()
    if lit then return end
    lit = true
    dk.lit = true
    dk.rTo = dk.flash
    Obs.stats.flashes = (Obs.stats.flashes or 0) + 1
    M.stats.lights = (M.stats.lights or 0) + 1
  end
  local wrapWait = p.wait
  M.run({ wait = function(s) if (a.t or 0) >= Anim.HIT_AT then work() end; wrapWait(s) end }, f, a, o)
  work()
  Anim.stop()
  p.say("ranger3.light_on", { mon = mon })
  return true
end

-- ranger3: the locked LIGHT call's hint in a dark room (the spot's quest offered or running)
function M.hintLight(session, f, p)
  return M.hint(session, f, p, nil, Calls.def("light"))
end

-- ranger4: the STAND-IN calls (CLIMB / DIVE / GUST / SOAR). The HM's own path (hm/HmObstacles climb / deep / shaft /
-- offerDefog, hm/HmFly) asks this when no party POKeMON can (one anchored line each, "-- ranger4"): with the call held, the
-- ranger question (YES / NO); YES = the RANGER SIGNAL, the partner runs in from behind Wes to HmAnim's stand point for
-- that target, and the HM path goes on with the partner as its member (its own animation starts at the same stand point:
-- no pop). Returns the new canUse result ({ ok = true, member = partner, ranger = call }; `ranger` = skip the HM's own
-- yes / no), { declined = true } on NO, or nil (no call: the HM's needs line + M.hintHm follow).
function M.standIn(session, f, p, hmId, u, hmTitle, target)
  if not u or u.ok or u.why == "no_badge" or u.why == "no_def" then return nil end
  local c = Calls.forHm(hmId)
  if not (c and Calls.BUILT[c.id] and Calls.unlocked(store(session), c.id)) then return nil end
  M.stats.offers = M.stats.offers + 1
  local mon = c.partner
  if not p.yesno("ranger1.call_ask", { move = hmTitle or "?", mon = mon }) then M.stats.declined = M.stats.declined + 1; return { ok = false, declined = true } end
  M.stats.calls = M.stats.calls + 1
  M.stats[c.id] = (M.stats[c.id] or 0) + 1
  p.say("ranger1.signal", { mon = mon })
  local partner = Calls.partner(c)
  local pl = f and f.player
  local Anim = require("src.colosseum.plus.hm.HmAnim")
  if pl then
    local tg = target or { pl.x, pl.y or 0, pl.z }
    local a = Anim.start(f, partner, tg, "push")
    M.flare(a, f)
    local act = a and a.actor
    if act then -- the run in: from behind Wes to the stand point HmAnim picked (the HM path's own start puts it there again)
      local fr = rad(pl.facing or 0)
      local sx, sz = act.x, act.z
      local bx, bz = sx - sin(fr) * M.RUN_IN, sz - cos(fr) * M.RUN_IN
      pcall(act.setRole, act, "walk"); act.role = nil
      local t, n = 0, 0
      while t < M.ARRIVE_S + 0.15 and n < 200 do
        n = n + 1
        t = a.t or (t + 1 / 60)
        local u2 = ease(t / M.ARRIVE_S)
        act.x, act.z = bx + (sx - bx) * u2, bz + (sz - bz) * u2
        act.facing = deg(math.atan2(sx - bx, sz - bz))
        p.wait(0)
        if Anim.cur ~= a then break end
      end
    else p.wait(M.ARRIVE_S) end
    Anim.stop()
  end
  return { ok = true, member = partner, index = 0, ranger = c }
end

-- ranger4: the locked stand-in call's hint (the spot's quest offered or running), after the HM's needs line
function M.hintHm(session, f, p, hmId)
  local c = Calls.forHm(hmId)
  if not c then return false end
  return M.hint(session, f, p, nil, c)
end

-- locked: name the spot once its quest is offered (or running)
function M.hint(session, f, p, o, cDef)
  local c = cDef or (o and Calls.forKind(o.kind)) -- ranger3: cDef (a room-wide need: LIGHT)
  local s = c and Calls.SPOTS[c.spot]
  if not s or Calls.unlocked(store(session), c.id) then return false end
  local open = false
  local st = store(session)
  if st and st.quest and st:quest(s.quest) then open = true end
  if not open and session and session.field and session.field.cond then
    local ok, v = pcall(session.field.cond, session.field, s.offer, f)
    open = ok and v and true or false
  end
  if not open then return false end
  M.stats.hints = M.stats.hints + 1
  p.say("ranger1.call_hint", { ranger = s.ranger, place = s.place })
  return true
end

-- the RANGER SIGNAL: a green flare shot up over Wes and arcing down, with trailing sparks - HmAnim's own particles
-- (square, gravity) in its window before the hit (HmAnim replaces its list with the work's effect at 0.7 s)
function M.flare(a, f)
  local pl = f and f.player
  if not (a and pl) then return 0 end
  local P = a.parts or {}
  local y0 = (pl.y or 0) + 14
  P[#P + 1] = { x = pl.x, y = y0, z = pl.z, vx = 0, vy = 118, vz = 0, s = 4.2, c = { 0.62, 1, 0.58 }, life = 0.7, look = "mote" } -- cpfxp1: look = its picture
  for i = 1, 10 do
    local ang = i * 2.399
    P[#P + 1] = { x = pl.x, y = y0 - i * 1.2, z = pl.z, vx = cos(ang) * (6 + i), vy = 110 - i * 7, vz = sin(ang) * (6 + i),
      look = "spark", s = 1.6 + (i % 3) * 0.6, c = (i % 2 == 0) and { 0.85, 1, 0.8 } or { 0.36, 0.86, 0.42 }, life = 0.5 + (i % 4) * 0.05 }
  end
  a.parts = P
  return #P
end

return M
