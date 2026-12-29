-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAILBIKE round 1: THE ORRE RAIL LINE - fast travel between the towns by train (COLOSSEUM_PLUS.md 42).
--
-- The line: ORRE RAIL ticket offices (rb1.station, an original model) in OUTSKIRT STAND, PHENAC CITY, PYRITE TOWN and
-- IRONHOLLOW RAIL DEPOT (the + place at the end of POSTGAME's R7 THE RAIL LINE - its freight line is the main line), and a
-- FLAG HALT (a request stop: a timetable board, a signal lamp and an agent, no building - the village has no flat ground
-- for one) at AGATE VILLAGE. A clerk sells the ride (free with the RAIL PASS: quest `rail`); the ride is a short in-engine
-- scene in the PASSENGER CAR (plus:rail_car: the car's own seat / window bays, original), then Wes steps off at the
-- destination's office. Now and then CIPHER boards the train (a HIJACK: a short battle sequence in the car).
--
-- This module is pure data + rules (tests read it without the app); plus/railbike/RailScript gives the quest scripts their
-- p.rail* calls. No disc data (rooms by name, positions in room units).

local M = {}
M.CAR = "plus:rail_car"
M.CAR_ENTRY = 1
M.PASS_FLAG = "items.has_rail_pass" -- the RAIL PASS (quest rail; a + KEY ITEM row 0x7EA0): every station sells rides
M.HIJACK_ODDS = 4                    -- one ride in this many (never the first ride, never two in a row)
M.FORCE_HIJACK = nil                 -- tests / the harness: true = the next ride is hijacked, false = never

-- the stations, in timetable order (the line's order along the map). `at` = the arrival spot { x, z, facing } in the room;
-- `minutes` = the timetable's run time from the line's first stop (the ride's text; the board's list)
M.STATIONS = {
  { id = "outskirt", title = "OUTSKIRT STAND", room = "S1_out", at = { 34, 8, 180 }, minutes = 0 }, -- cprail1: with the office (was -106,46: inside gym 2)
  { id = "phenac", title = "PHENAC CITY", room = "M1_out", at = { -36, 312, 180 }, minutes = 25 }, -- cprail1: inside the gate (was -112,362: outside the city wall)
  { id = "pyrite", title = "PYRITE TOWN", room = "M2_out", at = { 24, 168, 180 }, minutes = 55 }, -- cprail1: in front of the office (was 24,110: behind its back wall)
  { id = "ironhollow", title = "IRONHOLLOW DEPOT", room = "plus:lq03_depot", at = { -54, 114, 180 }, minutes = 80, open = { discFlag = 1101 } },
  { id = "agate", title = "AGATE VILLAGE", room = "M3_out", at = { -130, 182, 90 }, minutes = 105, halt = true },
}
M.BY_ID = {}
for i, s in ipairs(M.STATIONS) do s.ix = i; M.BY_ID[s.id] = s end

M.stats = { rides = 0, hijacks = 0, arrivals = 0 }

-- ---- pure ---------------------------------------------------------------------------------------------------------
function M.station(id) return M.BY_ID[id] end

-- is a station served now? `cond(c)` = the + condition test (PlusField:cond), nil = everything open (tests)
function M.served(s, cond)
  if not s then return false end
  if s.open and cond then return cond(s.open) and true or false end
  return true
end

-- the destinations from `here` (every served station but this one) -> list of stations
function M.destinations(here, cond)
  local out = {}
  for _, s in ipairs(M.STATIONS) do
    if s.id ~= here and M.served(s, cond) then out[#out + 1] = s end
  end
  return out
end

-- the run time between two stations (minutes on the timetable)
function M.runMinutes(a, b)
  local sa, sb = M.BY_ID[a], M.BY_ID[b]
  if not (sa and sb) then return 0 end
  return math.abs(sb.minutes - sa.minutes)
end

-- the timetable board's lines for a station: the next departures (each destination with its run time), on the clock
-- minute `now` (departures every 30 minutes, on :10 and :40)
function M.timetable(here, now, cond)
  now = math.floor(tonumber(now) or 0) % 1440
  local nextDep = now + (10 - now % 30) % 30
  local lines = {}
  for _, s in ipairs(M.destinations(here, cond)) do
    local arr = (nextDep + M.runMinutes(here, s.id)) % 1440
    lines[#lines + 1] = { to = s.title, dep = ("%02d:%02d"):format(math.floor(nextDep / 60) % 24, nextDep % 60),
      arr = ("%02d:%02d"):format(math.floor(arr / 60), arr % 60), mins = M.runMinutes(here, s.id), halt = s.halt }
  end
  return lines, nextDep
end

-- railbike2: the FARE (P$) between two stations: a base and so much a timetable minute (the RAIL PASS opens the line; the
-- ride itself is paid at the window, like the marts' prices)
M.FARE_BASE, M.FARE_MIN = 100, 6
function M.fare(a, b)
  if not (M.BY_ID[a] and M.BY_ID[b]) or a == b then return 0 end
  return M.FARE_BASE + M.FARE_MIN * M.runMinutes(a, b)
end

-- railbike2: the HIJACKERS scale with the party: never below their listed level, else the party's best less 4, rising by one a
-- POKeMON down the team (k of n), capped at 100
function M.scaledLevel(listed, top, k, n)
  listed, top = tonumber(listed) or 5, tonumber(top) or 0
  local want = top - 4 + math.floor(((k or 1) - 1) * 3 / math.max(1, (n or 1) - 1 + 1e-9) + 0.5)
  return math.max(listed, math.min(100, want))
end

-- the hijack roll: ride number n (1 = the first ride), lastWas = the ride before was hijacked, r = a roll in [0, 1)
function M.hijackRoll(n, lastWas, r)
  if M.FORCE_HIJACK ~= nil then return M.FORCE_HIJACK and true or false end
  if (tonumber(n) or 0) <= 1 or lastWas then return false end
  return (tonumber(r) or 1) < 1 / M.HIJACK_ODDS
end

return M
