-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DAYNIGHT round 1 (2026-12-22): the CLOCK every day / night rule reads (COLOSSEUM_PLUS.md 44).
--
-- One clock for the whole + world: the road's (road/RoadPatch.clockMinutes - the real clock, or the developer's
-- colosseum_plus/dev/clock.txt "HH:MM"), its phases (RoadPatch.PHASES: night until 05:00, dawn, day from 07:00, dusk
-- from 17:00, night from 19:30) - the same clock the sky, the night lights and the night wild tables already use.
--
-- New + CONDITIONS (plus/PlusCond hands them here; any `when` of a person, prop, trigger, door or zone may use them):
--   { clock = { "HH:MM", "HH:MM" } }   between the two times (wraps past midnight: { "22:00", "06:00" })
--   { phase = "night" | { "dusk", "night" } }   the sky's phase now
--   { raid = "<target id>", is? }      a CIPHER RAID holds that building now (daynight/CipherRaid), not yet cleared
--   any of them with `is = false` = the opposite
-- Pure apart from the clock read (tests set M.forceMinute).

local M = {}
M.stats = { tests = 0 }

-- ---- daynight2: THE GAME CLOCK (user request 2026-12-22, COLOSSEUM_PLUS.md 44.10) ------------------------------------------
-- "Add a setting for normal day night cycle that will be default that has a full day equal 3 hours in real day time and the
-- other option to follow actual real clock". OPTIONS -> TEXT & GAMEPLAY -> DAY/NIGHT CYCLE (ColoOptionsSettings `dayCycle`):
--   NORMAL (default)  a GAME clock kept in the save (doc.daynight.clock = { t = game minutes since day 0, at = os.time() });
--                     it runs at RATE = 8 x real time while playing (a 24 h game day = 3 real hours) and ALSO while the game
--                     is closed (from the saved real timestamp, capped at OFFLINE_CAP game minutes = one game day / 3 real
--                     hours - so a long break never skips days of raids). A new save starts at START (08:00, day 0).
--   REAL CLOCK        the device's local clock (r1's behaviour); dayIndex = the calendar day.
-- The developer's colosseum_plus/dev/clock.txt "HH:MM" wins over both (minute of day; the day index stays the mode's).
-- road/RoadPatch.clockMinutes is pointed here at run time (DayNight.install), so the sky, the night lights, the night wild
-- tables, Weather2's day zones and every `when` read ONE clock.
M.RATE = 8
M.START = 8 * 60
M.OFFLINE_CAP = 1440
M.devRate = 1 -- (harness time-lapse only: logged by the caller)
M.store = nil -- the + save store (DayNight.install)

function M.mode()
  if M.forceMode then return M.forceMode end
  local now = love and love.timer and love.timer.getTime() or os.clock()
  local c = M._modeCache
  if c and now - c.t < 1 then return c.v end
  local v = "normal"
  local ok, OS = pcall(require, "src.colosseum.ColoOptionsSettings")
  if ok and OS and OS.get and OS.doc then local okG, x = pcall(function() return OS.get(OS.doc(), "dayCycle") end); if okG and (x == "real" or x == "normal") then v = x end end
  M._modeCache = { t = now, v = v }
  return v
end

-- the developer's clock file (read once a second; nil without one)
function M.devMinute()
  local now = love and love.timer and love.timer.getTime() or os.clock()
  local c = M._dev
  if c and now - c.t < 1 then return c.m end
  local m
  if love and love.filesystem then
    local okE, PM = pcall(require, "src.colosseum.plus.PlusMode")
    if okE and PM.editorEnabled and PM.editorEnabled() then
      local ok, s = pcall(love.filesystem.read, "colosseum_plus/dev/clock.txt")
      local h, mm = nil, nil
      if ok and type(s) == "string" then h, mm = s:match("^%s*(%d+):(%d+)") end
      if h then m = (tonumber(h) % 24) * 60 + tonumber(mm) % 60 end
    end
  end
  M._dev = { t = now, m = m }
  return m
end

-- the save's game clock record (made at START on first use)
function M.rec(store)
  store = store or M.store
  local doc = store and store.doc
  if not doc then return nil end
  doc.daynight = type(doc.daynight) == "table" and doc.daynight or {}
  local c = doc.daynight.clock
  if type(c) ~= "table" or type(c.t) ~= "number" then c = { t = M.START, at = os.time() }; doc.daynight.clock = c; store.dirty = true end
  return c
end

-- pure: game minutes gained over `realSecs` (RATE x), the offline cap applied when `offline`
function M.gain(realSecs, offline, rate)
  local g = math.max(0, realSecs or 0) / 60 * (rate or M.RATE)
  if offline then g = math.min(g, M.OFFLINE_CAP) end
  return g
end

-- per frame (DayNight.tick): the game clock runs (real elapsed time, not frames - SPEED-proof); once per session the
-- time the game was closed is added (capped)
function M.advance(store)
  local c = M.rec(store)
  if not c then return end
  local now = love and love.timer and love.timer.getTime() or os.clock()
  if M._session ~= store then
    M._session, M._last = store, now
    local off = M.gain(os.time() - (c.at or os.time()), true)
    c.t = c.t + off
    M.offlineGain = off
  end
  local dt = now - (M._last or now)
  M._last = now
  if dt > 0 then c.t = c.t + M.gain(math.min(dt, 600), false) * (M.devRate or 1) end -- (a long battle / menu with no tick still counts)
  c.at = os.time()
  M._dirtyT = (M._dirtyT or 0) + dt
  if M._dirtyT > 30 then M._dirtyT = 0; store.dirty = true end
end

-- minute of the day now (0 .. 1439.x), second value: true when the developer's clock file set it
function M.minute()
  if M.forceMinute then return M.forceMinute, false end
  local dm = M.devMinute()
  if dm then return dm, true end
  if M.mode() == "real" or not M.store then -- (no + session yet - a test, the launcher: the device's clock)
    local t = os.date("*t")
    return t.hour * 60 + t.min + (t.sec or 0) / 60, false
  end
  local c = M.store and M.rec(M.store)
  return ((c and c.t) or M.START) % 1440, false
end

-- daynight2 (LEGENDS' Field Research asked for it): an integer that goes up by one per GAME day - NORMAL: the game clock's
-- day (one per 3 real hours); REAL CLOCK: the calendar day (local). The raids' slots and the roamers' days use it too.
function M.dayIndex()
  if M.forceDay then return M.forceDay end
  if M.mode() == "real" or not M.store then -- (no + session: the calendar day)
    local t = os.date("*t")
    return math.floor(os.time({ year = t.year, month = t.month, day = t.day, hour = 12 }) / 86400)
  end
  local c = M.store and M.rec(M.store)
  return math.floor(((c and c.t) or M.START) / 1440)
end

-- the game clock set by hand (tests / FIXTUREs): to minute-of-day `m` on the current day
function M.setGameMinute(m)
  local c = M.rec(M.store)
  if not c then return end
  c.t = math.floor(c.t / 1440) * 1440 + (m % 1440)
end

-- "HH:MM" -> minutes (a number passes through)
function M.parse(s)
  if type(s) == "number" then return s % 1440 end
  local h, m = tostring(s or ""):match("^%s*(%d+):(%d+)")
  if not h then return nil end
  return (tonumber(h) % 24) * 60 + tonumber(m) % 60
end

-- is minute m inside [a, b)? (b <= a wraps past midnight)
function M.within(m, a, b)
  a, b = M.parse(a), M.parse(b)
  if not (a and b) then return false end
  m = m % 1440
  if a == b then return true end
  if a < b then return m >= a and m < b end
  return m >= a or m < b
end

-- the phase name at minute m (RoadPatch.PHASES; the same blend midpoint the sky uses)
function M.phase(m)
  if M.forcePhase then return M.forcePhase end
  m = m or M.minute()
  local ok, RP = pcall(require, "src.colosseum.plus.road.RoadPatch")
  if ok and RP and RP.lightAt then
    local okL, l = pcall(RP.lightAt, m)
    if okL and l and l.phase then return l.phase end
  end
  if m < 300 or m >= 1170 then return "night" elseif m < 420 then return "dawn" elseif m < 1020 then return "day" end
  return "dusk"
end
function M.isNight(m) return M.phase(m) == "night" end

-- "21:07"
function M.hhmm(m)
  m = math.floor((m or M.minute()) % 1440)
  return ("%02d:%02d"):format(math.floor(m / 60), m % 60)
end

-- minutes until the clock next reaches t (0 .. 1439)
function M.until_(t, m)
  t = M.parse(t); m = m or M.minute()
  if not t then return nil end
  return (t - m) % 1440
end

-- is c one of this module's conditions?
function M.owns(c)
  return type(c) == "table" and (c.clock ~= nil or c.phase ~= nil or c.raid ~= nil)
end

-- PlusCond's test for the clock / phase / raid conditions (ctx as PlusCond's)
function M.test(c, ctx)
  M.stats.tests = M.stats.tests + 1
  local v = true
  if c.clock ~= nil then
    local cl = c.clock
    v = type(cl) == "table" and M.within(M.minute(), cl[1] or cl.from, cl[2] or cl.to) or false
  elseif c.phase ~= nil then
    local now = M.phase()
    if type(c.phase) == "table" then
      v = false
      for _, ph in ipairs(c.phase) do if ph == now then v = true end end
    else v = (c.phase == now) end
  elseif c.raid ~= nil then
    local okR, CR = pcall(require, "src.colosseum.plus.daynight.CipherRaid")
    v = okR and CR.activeFor and CR.activeFor(c.raid, ctx) or false
  end
  if c.is == false then return not v end
  return v and true or false
end

function M.why(c, ctx)
  if M.test(c, ctx) then return nil end
  local neg = c.is == false
  if c.clock ~= nil then
    local cl = c.clock
    return ("%s %s-%s (now %s)"):format(neg and "outside" or "between", tostring(cl[1] or cl.from), tostring(cl[2] or cl.to), M.hhmm())
  end
  if c.phase ~= nil then
    local p = type(c.phase) == "table" and table.concat(c.phase, "/") or tostring(c.phase)
    return ("%s %s (now %s)"):format(neg and "not at" or "at", p, M.phase())
  end
  if c.raid ~= nil then return ("%s Cipher raid at %s"):format(neg and "no" or "a", tostring(c.raid)) end
  return "condition not met"
end

-- PlusContent's validator for these conditions: returns an error text or nil
function M.validate(c)
  if c.clock ~= nil then
    local cl = c.clock
    if type(cl) ~= "table" or not M.parse(cl[1] or cl.from) or not M.parse(cl[2] or cl.to) then return "clock = { \"HH:MM\", \"HH:MM\" }" end
  elseif c.phase ~= nil then
    local okP = { night = true, dawn = true, day = true, dusk = true }
    local l = type(c.phase) == "table" and c.phase or { c.phase }
    for _, p in ipairs(l) do if not okP[p] then return "phase = night | dawn | day | dusk (or a list)" end end
  elseif c.raid ~= nil then
    if type(c.raid) ~= "string" then return "raid = \"<target id>\"" end
  end
  if c.is ~= nil and type(c.is) ~= "boolean" then return "is = true or false" end
  return nil
end

return M
