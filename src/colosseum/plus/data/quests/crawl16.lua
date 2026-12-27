-- COLOSSEUM+ POSTGAME round 16: THE COLLECTOR'S CRAWLER, a MOVING STOP (COLOSSEUM_PLUS.md 15.3: "The Collector's sand-crawler (E13) is
-- a moving stop: it drives a loop over R10 / R13 / R14 and can be boarded where it parks"). Not a tracked quest (no offer).
-- After E13 (`e13.done`) the crawler's freed DRIVER waits in its CARGO HOLD (roomAdds below) and drives it where Wes asks:
--   * THE SCOURED FLATS (where E13 left it parked: neither flag below - the hold's own ways out to the flats, as before),
--   * R10 THE CALDERA ROAD   -> `crawl16.at_r10` (road_r10's parking: the hull, a boarding door at its stern ramp, entry 6),
--   * R14 THE GLASS FLATS    -> `crawl16.at_r14` (road_r14's parking, the same).
-- The PER-SAVE CRAWLER LOCATION is those two flags (never both): the hold's exits follow it (its flats doors need neither - an
-- anchored "-- postgame16" edit in rooms/e13_hold.lua; the road doors below need theirs), the flats hide the crawler and close its
-- boarding doors while it is away (plus/spire/CrawlerField + SpireLink, "-- postgame16"), the roads show it only where it is.
local AWAY = { any = { { flag = "crawl16.at_r10" }, { flag = "crawl16.at_r14" } } }
return {
  kind = "quest",
  id = "crawl16",
  title = "The Collector's crawler",
  placeholder = true,
  flags = { "at_r10", "at_r14", "met_driver" },
  speakers = { driver = { name = "driver_name", npc = "crawl16_driver" } },
  roomAdds = {
    { room = "plus:e13_hold",
      npcs = { { id = "crawl16_driver", char = 43, x = 44, y = 0, z = 196, f = 270, talk = "crawl16.talk_driver", name = "crawl16.driver_name", when = { all = { { flag = "e13.done" }, { credits = true } } } } }, -- cpcred1: E13 is pre-credits now; the driver's post-game runs wait for the credits
      doors = {
        { id = "to_road_r10", x = 0, y = 0, z = 222, r = 10, to = { room = "plus:road_r10", entry = 6 }, when = { flag = "crawl16.at_r10" } },
        { id = "to_road_r14", x = 0, y = 0, z = 222, r = 10, to = { room = "plus:road_r14", entry = 6 }, when = { flag = "crawl16.at_r14" } },
      } },
  },
  away = AWAY,
  scripts = {
    talk_driver = function(p)
      p.speaker("driver")
      if not p.flag("met_driver") then p.say("driver_hello"); p.setFlag("met_driver") else p.say("driver_again") end
      local where = p.flag("at_r10") and "driver_now_r10" or (p.flag("at_r14") and "driver_now_r14" or "driver_now_flats")
      p.say(where)
      local i = p.choose("driver_where", { "THE SCOURED FLATS", "R10 THE CALDERA ROAD", "R14 THE GLASS FLATS", "STAY PUT" })
      if i == 1 then p.setFlag("at_r10", false); p.setFlag("at_r14", false); p.say("driver_go_flats")
      elseif i == 2 then p.setFlag("at_r14", false); p.setFlag("at_r10", true); p.say("driver_go_r10")
      elseif i == 3 then p.setFlag("at_r10", false); p.setFlag("at_r14", true); p.say("driver_go_r14")
      else p.say("driver_stay") end
    end,
  },
}
