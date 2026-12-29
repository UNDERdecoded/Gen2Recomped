-- COLOSSEUM+ RAILBIKE round 1: side quest RAIL "The Line Reopens" + THE ORRE RAIL LINE's people and scripts (COLOSSEUM_PLUS.md
-- 42). Offered once I7's gate is open (disc flag 1101, READ ONLY - the gate POSTGAME's R7 THE RAIL LINE opens with):
--   STATIONMASTER HOLT (PYRITE's ticket office) -> ride R7 to IRONHOLLOW RAIL DEPOT -> DISPATCHER VELA signs the line clear
--   and hands over the RAIL PASS (a + KEY ITEM) -> the FIRST TRAIN back to PYRITE (the ride scene) -> HOLT's welcome (the
--   RAIL BEARINGS, a SPEED part for the bike) = done. From then on every ticket window (OUTSKIRT STAND, PHENAC, PYRITE,
--   IRONHOLLOW, the AGATE flag halt) sells rides; the ride is a scene in the PASSENGER CAR (plus:rail_car) and now and then
--   CIPHER boards the train (the HIJACK: two battles in the car; the first one foiled gives the CIPHER NITRO).
-- The stations stand in overlays (overlays/<town>_rail.lua) and, at the depot, by roomAdds below (no edit to its file).
-- Rules / data: plus/railbike/RailLine; calls: plus/railbike/RailScript (p.rail*). Original lines (text/en/rail.lua).
local OPEN = { discFlag = 1101 }
local function clerk(p, here, hello)
  if not p.railOpen() then p.say("clerk_closed"); return end
  local labels, ids = p.railDestinations(here)
  local opts = {}
  for i, l in ipairs(labels) do opts[i] = ("%s  P%d"):format(l, p.railFare(here, ids[i])) end -- railbike2: the fares
  opts[#opts + 1] = "CANCEL"
  local i = p.choose(hello or "clerk_hello", opts, { money = p.railMoney() })
  if not i or i > #ids then p.say("clerk_cancel"); return end
  local fare = p.railFare(here, ids[i])
  if not p.railPay(fare) then p.say("clerk_no_money", { fare = fare }); return end
  p.say("clerk_board", { to = labels[i], fare = fare })
  p.setFlag("hijack_on", false)
  p.railBoard(here, ids[i])
end
local function board(p, here, title)
  local lines = p.railOpen() and p.railTimetable(here) or nil
  p.speaker(nil)
  if not lines then p.say("board_closed"); return end
  p.say("board_title", { here = title })
  local v = {}
  for k = 1, 6 do v["l" .. k] = lines[k] or "" end
  p.say("board_lines", v)
end
return {
  kind = "quest",
  id = "rail",
  title = "The Line Reopens",
  type = "side",
  chapter = "I7",
  offer = OPEN,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M2_out", x = 4, z = 150, label = "rail.where" }, -- cprail1: HOLT's spot (was -20,100, before the office moved)
  giver = "holt",
  flags = { "asked", "cleared", "done", "riding", "hijack", "hijack_on", "last_hijack", "nitro", "first_ride", "welcomed", "view_seen" }, -- cpol2: view_seen (RailScript: the train watched from outside once)
  speakers = {
    holt = { name = "holt_name", npc = "rail_holt" },
    vela = { name = "vela_name", npc = "rail_vela" },
    conductor = { name = "conductor_name", npc = "rail_conductor" },
    clerk = { name = "clerk_name" },
    agent = { name = "agent_name", npc = "rail_agate_agent" },
    peon = { name = "peon_name", npc = "rail_peon_a" },
    druse = { name = "peon_b_name", npc = "rail_peon_b" },
    rui = { name = "rui_name" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:lq03_depot", x = -90, z = 92 } },
    { id = "clear", text = "step_clear", flag = "done", where = { room = "M2_out", x = 4, z = 150 } }, -- cprail1
  },
  -- IRONHOLLOW RAIL DEPOT: the line's office by the yard (no edit to the depot's file)
  roomAdds = {
    { room = "plus:lq03_depot",
      npcs = {
        { id = "rail_vela", char = 31, x = -90, y = 0, z = 92, f = 0, talk = "rail.talk_vela", name = "rail.vela_name", when = OPEN },
        { id = "rail_depot_clerk", char = 16, x = -66, y = 0, z = 90, f = 0, talk = "rail.talk_clerk_ironhollow", name = "rail.clerk_name", when = OPEN },
      },
      triggers = {
        { id = "rail_depot_board", x = -28, y = 0, z = 86, w = 12, d = 6, script = "rail.board_ironhollow", uxHint = "clue" },
      },
      props = {
        { id = "rail_depot_boardp", piece = "rb1.board", x = -28, y = 0, z = 80, f = 0 },
        { id = "rail_depot_office", piece = "rb1.station", x = -60, y = 0, z = 74, f = 0 },
        { id = "rail_depot_lamp", piece = "lights.street_lamp", x = -86, y = 0, z = 80, f = 0, solid = false },
      } },
  },
  scripts = {
    -- PYRITE: HOLT (the quest; the window once the line runs)
    talk_holt = function(p)
      p.speaker("holt")
      if not (p.discFlag and p.discFlag(1101)) then p.say("holt_closed"); return end
      if not p.flag("asked") then
        p.say("holt_closed"); p.say("holt_ask_1"); p.say("holt_ask_2")
        p.setFlag("asked"); p.setQuest("active")
        return
      end
      if not p.flag("cleared") then p.say("holt_waiting"); return end
      if p.flag("done") then p.say("holt_after") end
      clerk(p, "pyrite")
    end,
    -- PYRITE: HOLT's welcome as the first train pulls in (a walk-in on the arrival spot, once)
    welcome = function(p)
      if p.flag("welcomed") or not p.flag("cleared") then return end
      p.setFlag("welcomed")
      p.scenePlay(nil, {
        { on = "rail_pyrite_office", frame = "wide", from = 10, elev = 30, secs = 0, hold = 0.8 },
        { on = { "rail_holt", "player" }, frame = "two", secs = 1.2, say = "holt_welcome_1", who = "holt" },
        { on = "rail_holt", frame = "medium", secs = 1.0, say = "holt_welcome_2", who = "holt" },
      }, { title = "rail.scene_open" })
      p.bikeGive("rail_bearings")
      p.setFlag("done"); p.setQuest("done")
    end,
    -- IRONHOLLOW: VELA
    talk_vela = function(p)
      p.speaker("vela")
      if not p.flag("asked") then p.say("vela_before"); return end
      if not p.flag("cleared") then
        p.say("vela_1")
        p.railGivePass()
        p.setFlag("cleared")
        p.speaker("vela"); p.say("vela_2")
      end
      if not p.flag("done") then
        if p.yesno("vela_ride") then p.setFlag("hijack_on", false); p.railBoard("ironhollow", "pyrite") else p.say("vela_later") end
        return
      end
      clerk(p, "ironhollow")
    end,
    -- the ticket windows and the halt
    talk_clerk_outskirt = function(p) p.speaker("clerk"); clerk(p, "outskirt") end,
    talk_clerk_phenac = function(p) p.speaker("clerk"); clerk(p, "phenac") end,
    talk_clerk_pyrite = function(p) p.speaker("clerk"); clerk(p, "pyrite") end,
    talk_clerk_ironhollow = function(p) p.speaker("clerk"); clerk(p, "ironhollow") end,
    talk_agent = function(p) p.speaker("agent"); clerk(p, "agate", "agent_hello") end,
    board_outskirt = function(p) board(p, "outskirt", "OUTSKIRT STAND") end,
    board_phenac = function(p) board(p, "phenac", "PHENAC CITY") end,
    board_pyrite = function(p) board(p, "pyrite", "PYRITE TOWN") end,
    board_ironhollow = function(p) board(p, "ironhollow", "IRONHOLLOW DEPOT") end,
    board_agate = function(p) board(p, "agate", "AGATE VILLAGE") end,
    -- THE RIDE (the passenger car's walk-in on Wes's seat: arrivals only)
    ride = function(p)
      local r = p.railRide()
      if not r then return end
      p.railScenery() -- railbike2: the land outside slides past (plus/railbike/RailCar)
      p.lock()
      p.sceneBars(true)
      if p.sceneTitle then p.sceneTitle("rail.scene_open") end
      -- cpol2 (coordinator: "the high camera sees over the car walls; the conductor two-shots are wide"): every shot stays
      -- INSIDE the car - eye heights under the lamps and the walls' tops, the two-shots from just past the cut-away side, over the near bench backs (fixed: no re-bearing)
      -- cpol3 (coordinator: the two-shot framing): the conductor stops INSIDE Wes's seat bay (x -12: between its benches, not
      -- behind the east bench's back at x -4) and every two-shot looks straight in from the cut-away side (from 0) down
      -- through the bay's legroom gap, the two bench backs framing the pair, a little higher (26 deg) over the near cushions
      -- cpol4 (coordinator: "the near bench backs fill a third of the frame - frame the people, not the furniture"): the
      -- benches are to scale now (backs 13 u, were 22), so the two-shots come in closer: elev 24, dist 50 (eye ~29 u)
      p.shot({ on = "player", frame = "medium", from = 272, elev = 6, dist = 140, secs = 0, hold = 1.4 }) -- down the aisle: the benches, the windows, the land sliding past
      p.speaker(nil)
      p.say("ride_2")
      p.walk("rail_conductor", -12, 3) -- railbike2: the conductor comes down the aisle from the nook to punch the ticket (cpol2: up to Wes's bay)
      p.shot({ on = { "rail_conductor", "player" }, frame = "two", from = 0, elev = 24, dist = 50, fixed = true, secs = 1.2, hold = 0.2 })
      p.speaker("conductor"); p.say("ride_1", { mins = r.mins, to = r.toTitle })
      if not p.flag("first_ride") then p.setFlag("first_ride"); p.say("ride_first") end
      p.shot({ on = "player", with = "rui", frame = "two", from = 0, elev = 24, dist = 50, fixed = true, secs = 1.2, hold = 0.2 })
      p.speaker("rui"); p.say("ride_rui")
      for _ = 1, 3 do if p.sceneShake then p.sceneShake(0.7, 0.35) end; p.wait(0.9) end -- railbike2: the rail joints' rattle
      if r.hijack then
        -- THE HIJACK: the brakes, CIPHER at both ends of the car, two battles
        if p.sceneShake then p.sceneShake(4, 0.9) end
        p.speaker(nil); p.say("hij_1")
        p.setFlag("hijack_on")
        p.wait(1.0)
        p.shot({ on = "rail_peon_a", frame = "medium", from = 290, elev = 12, dist = 70, secs = 0.8, hold = 0.2 }) -- cpol2: from up the aisle, inside the car
        if p.alert then p.alert("rail_peon_a"); p.wait(0.7) end
        p.speaker("peon"); p.say("hij_2"); p.say("hij_3")
        p.walk("rail_peon_a", 30, 2)
        p.shot({ on = "player", with = "rui", frame = "two", from = 0, elev = 24, dist = 50, fixed = true, secs = 0.8, hold = 0.1 })
        p.speaker("rui"); p.say("hij_rui")
        p.sceneBars(false)
        local res = p.railFight("peon_a") -- railbike2: scaled to the party
        p.sceneBars(true)
        if res == "won" then
          p.shot({ on = "rail_peon_b", frame = "medium", from = 90, elev = 10, dist = 64, secs = 0.8, hold = 0.2 }) -- cpol2: inside the car
          p.speaker("druse"); p.say("hij_b_1")
          p.walk("rail_peon_b", -60, 2)
          p.sceneBars(false)
          res = p.railFight("peon_b")
          p.sceneBars(true)
        end
        if res == "won" then
          p.shot({ on = { "rail_peon_b", "rail_peon_a" }, frame = "two", from = 272, elev = 6, dist = 150, secs = 0.8, hold = 0.2 }) -- cpol2: down the aisle
          p.speaker("druse"); p.say("hij_flee")
          p.setFlag("hijack_on", false)
          p.wait(0.8)
          p.walk("rail_conductor", -12, 2.5) -- cpol2: the conductor comes back down the aisle to Wes (after the battles the car's people stand at their own spots again)
          p.shot({ on = { "rail_conductor", "player" }, frame = "two", from = 0, elev = 24, dist = 50, fixed = true, secs = 1.0, hold = 0.2 })
          p.speaker("conductor")
          if not p.flag("nitro") then p.say("hij_conductor"); p.setFlag("nitro"); p.bikeGive("cipher_nitro") else p.say("hij_again") end
        else
          p.setFlag("hijack_on", false)
          p.speaker(nil); p.say("hij_lost")
        end
      end
      p.shot({ on = { "rail_conductor", "player" }, frame = "two", from = 0, elev = 24, dist = 50, fixed = true, secs = 1.0, hold = 0.3 }) -- cpol2: a close two-shot inside the car
      p.speaker("conductor"); p.say("ride_arrive", { to = r.toTitle })
      p.sceneEnd(0.6); p.wait(0.65); p.sceneBars(false)
      p.railArrive()
    end,
    -- railbike2: in the car (any way in: the scenery runs while Wes is aboard)
    car_in = function(p) p.railScenery() end,
    -- the car's end door (a CONTINUE inside the car, or a walk to it): never a dead end
    leave = function(p, arg)
      p.speaker(nil)
      if p.flag("riding") then p.say("leave_moving"); return end
      if p.yesno("leave_car") then p.railArrive() end
    end,
  },
}
