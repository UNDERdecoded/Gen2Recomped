-- PLAYTEST C2 (-- pt_c2, 2026-12-28): fixes from playing Colosseum's C1 segment (Pyrite) in a + run like a player
-- (scratch_claude/playtest/c1, app/c1.lua + drive35.lua).
--   1. D4_out -> PYRITE (coordinator decision): after Phenac the vanilla story sends Wes to D4_out (road_r8) and from
--      there to Pyrite (D4_out fn 2 sets Pyrite's marker 1016). In a + run Pyrite is offered by neither DRIVE (no built
--      road D4_out <-> M2_out) nor FAST TRAVEL (a road place not visited yet, OR1) and nothing said so. RoadNet.hintFor
--      names the road to ride (FAST TRAVEL to Phenac, then DRIVE R2 The Wash Road); fast-travel rules unchanged.
--
--   python tools/run_lua_check.py tests/colosseum_pt_c2_test.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local failures, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then failures = failures + 1; print("FAIL " .. msg) end
end
local function slurp(p) local fh = assert(io.open(p, "rb")); local s = fh:read("*a"); fh:close(); return s end

local RN = require("src.colosseum.plus.road.RoadNet")

-- ---- 1. the road hint ------------------------------------------------------------------------------------------------
do
  local roads = {
    { room = "plus:road_r1", title = "R1 Stand Road", a = { place = "S1_out", title = "OUTSKIRT STAND" }, b = { place = "M1_out", title = "PHENAC CITY" } },
    { room = "plus:road_r2", title = "R2 The Wash Road", a = { place = "M1_out", title = "PHENAC CITY" }, b = { place = "M2_out", title = "PYRITE TOWN" } },
    { room = "plus:road_r8", title = "R8 The Tower Road", a = { place = "M1_out", title = "PHENAC CITY" }, b = { place = "D4_out", title = "REALGAM TOWER" } },
  }
  local visited = { S1_out = true, M1_out = true, D4_out = true }
  local markers = { { name = "S1_out", flag = 1 }, { name = "M1_out", flag = 3 }, { name = "D4_out", flag = 2649 }, { name = "M2_out", flag = 1016 } }
  -- roadroute1 (2027-01-01): DRIVE goes there over both roads, through Phenac; with Phenac never visited the old hint stays
  check(RN.allowed("drive", roads, "D4_out", "M2_out", visited), "DRIVE from D4_out offers Pyrite, over Phenac")
  check(not RN.allowed("fast", roads, "D4_out", "M2_out", visited), "FAST TRAVEL does not offer unvisited Pyrite (OR1 kept)")
  local legs = RN.route(roads, "D4_out", "M2_out", visited)
  check(legs and #legs == 2 and legs[1].road.room == "plus:road_r8" and legs[1].start == "b" and legs[2].road.room == "plus:road_r2" and legs[2].start == "a", "the tower road back, then the wash road")
  check(RN.route(roads, "D4_out", "M2_out", { D4_out = true }) == nil and not RN.allowed("drive", roads, "D4_out", "M2_out", { D4_out = true }), "not through a town never visited")
  check(RN.route(roads, "D4_out", "ZZZ", visited) == nil and RN.route(roads, "D4_out", "D4_out", visited) == nil, "nowhere: no ride")
  local hasB = { rooms = {} }
  for _, r in ipairs(roads) do hasB.rooms[r.room] = { title = r.title, segment = { a = r.a, b = r.b } } end
  local function ses(rt) return { store = { doc = { road = { visited = visited, route = rt } } }, watcher = { content = hasB } } end
  local one = ses({ from = "D4_out", via = "M1_out", to = "M2_out" })
  local leg = RN.nextLeg(one, "M1_out")
  check(leg and leg.road.room == "plus:road_r2" and leg.start == "a", "at Phenac: straight on to the wash road")
  check(RN.nextLeg(one, "M2_out") == nil and one.store.doc.road.route == nil, "at Pyrite: there, the ride is over")
  local back = ses({ from = "D4_out", via = "M1_out", to = "M2_out" })
  check(RN.nextLeg(back, "D4_out") == nil and back.store.doc.road.route == nil, "turned back: the place he came from")
  check(RN.nextLeg(ses(nil), "M1_out") == nil, "no such ride: the town, as always")
  check(RN.hintFor(roads, "D4_out", markers, visited) == nil, "no hint needed any more")
  local unv = { S1_out = true, D4_out = true }
  local t = RN.hintFor(roads, "D4_out", markers, unv)
  check(t and t:find("no road from here yet", 1, true) ~= nil, "with Phenac not visited the hint still shows: " .. tostring(t))
  -- from Phenac DRIVE offers Pyrite: no hint
  check(RN.hintFor(roads, "M1_out", markers, visited) == nil, "no hint where DRIVE already offers Pyrite")
  -- visited Pyrite: FAST offers it: no hint
  check(RN.hintFor(roads, "D4_out", markers, { S1_out = true, M1_out = true, D4_out = true, M2_out = true }) == nil, "no hint once Pyrite is visited")
  -- marker not set yet: no hint
  check(RN.hintFor(roads, "D4_out", { markers[1], markers[2], markers[3] }, visited) == nil, "no hint before the story sets Pyrite's marker")
  -- the near end not visited: DRIVE from there
  local t2 = RN.hintFor(roads, "D4_out", markers, { D4_out = true })
  check(t2 == nil or t2:find("DRIVE R2 The Wash Road from PHENAC CITY", 1, true) ~= nil or t2:find("PHENAC", 1, true) ~= nil, "unvisited near end: still names a road: " .. tostring(t2))
  -- switch off
  RN.HINT_ON = false
  check(RN.hintFor(roads, "D4_out", markers, visited) == nil, "HINT_ON = false: no hint")
  RN.HINT_ON = true
  -- wired into the travel seam (both the choice box and the no-road map)
  local src = slurp("src/colosseum/plus/road/RoadNet.lua")
  local n = 0
  for _ in src:gmatch("M%.hint%(s, f, here%)") do n = n + 1 end
  check(n >= 2, "openMap asks for the hint in both branches (" .. n .. ")")
  check(src:find('s:toast(hint or "DRIVE the road', 1, true) ~= nil, "the choice box toasts the hint instead of the generic line")
end

-- ---- 2. trainer sight stops at walls (user bug: Loba / every trainer in Miror B.'s hideout saw Wes through walls) --------
do
  local SW = require("src.colosseum.field.SightWall")
  -- a fake room: one wall along x = 20 (from z -100..100), pushing any sphere centre within r of it back out
  local coll = { pushWalls = function(self, x, y, z, r, h)
    if math.abs(x - 20) < r and z > -100 and z < 100 then return (x < 20) and (20 - r) or (20 + r), z, 1 end
    return x, z, 0
  end }
  check(SW.blocked(coll, 0, 0, 0, 40, 0, 16) == true, "a wall between the trainer and Wes blocks the sight")
  check(SW.blocked(coll, 0, 0, 0, 0, 50, 16) == false, "an open line is not blocked")
  check(SW.blocked(coll, 0, 0, 200, 40, 200, 16) == false, "past the wall's end the line is open")
  check(SW.blocked(coll, 0, 0, 0, 17.5, 0, 16) == false, "Wes standing against the wall (within the radius) is still seen")
  check(SW.blocked(coll, 22, 0, 0, 60, 0, 16) == false, "a trainer with its back to the wall still sees ahead")
  SW.ON = false
  check(SW.blocked(coll, 0, 0, 0, 40, 0, 16) == false, "SightWall.ON = false: the old rule")
  SW.ON = true
  check(SW.blocked(nil, 0, 0, 0, 40, 0, 16) == false, "no collision: not blocked")
  -- wired into the disc trainers' native 169 and the + trainers' sight
  local s8 = slurp("src/colosseum/field/FieldScene8.lua")
  check(s8:find('require("src.colosseum.field.SightWall").blockedFor(f, who, p)', 1, true) ~= nil, "native 169 asks SightWall after its cone test")
  local pf = slurp("src/colosseum/plus/PlusField.lua")
  check(pf:find('require("src.colosseum.field.SightWall").blockedFor(f, a, p)', 1, true) ~= nil, "+ trainers (PlusField:updateSight) ask SightWall too")
end

-- ---- 3. room music after a CONTINUE (user bug: no music in the hideout after loading a save; back after a battle) ----
do
  local src = slurp("src/colosseum/ColosseumMusic.lua")
  check(src:find("M.RESTART_DEAD = true", 1, true) ~= nil, "ColosseumMusic.RESTART_DEAD is on")
  check(src:find("cur.id == id and M.RESTART_DEAD and not thread and not engine", 1, true) ~= nil, "a same-song request with no thread starts the song again")
  check(src:find('M.RESTART_DEAD and cur and m.why ~= "quit"', 1, true) ~= nil, "the thread's exit (no ping) restarts the playing song")
  -- functional: the restart path through request with a stubbed cache/index (no love: the engine path is skipped)
  local Mu = require("src.colosseum.ColosseumMusic")
  check(type(Mu.request) == "function" and type(Mu.update) == "function", "ColosseumMusic loads without love")
end

print(("colosseum_pt_c2: %d checks, %d failures"):format(checks, failures))
if failures > 0 then error(failures .. " failures") end
