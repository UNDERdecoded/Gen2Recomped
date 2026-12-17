-- COLOSSEUM+ round 12: the people of CINDERSTEP, the volcano town (COLOSSEUM_PLUS.md 16.17) - the POKeMON CENTER's
-- nurse (a rest across the counter), the CINDER SUPPLY's clerk (the disc's own mart window through p.mart), the
-- townsfolk, the potter's gift, the elder's tale and the VIEWPOINT over the volcano. Not a tracked quest (no offer,
-- no JOURNAL entry). Original lines only (text/en/cinderstep.lua).
local function line(sp, key) return function(p) p.speaker(sp); p.say(key) end end
return {
  kind = "quest",
  id = "cinder",
  title = "Cinderstep",
  placeholder = true,
  martApi = true,           -- p.mart(n) for the clerk (assets/Buildings wraps this quest's scripts)
  flags = { "visited", "potter_gift", "elder_gift", "heard_elder", "saw_view" },
  speakers = {
    nurse = { name = "nurse_name", npc = "cinder_nurse" }, clerk = { name = "clerk_name", npc = "cinder_clerk" },
    warden = { name = "warden_name", npc = "warden" }, kid = { name = "kid_name", npc = "pond_kid" },
    hiker = { name = "hiker_name", npc = "hiker" }, son = { name = "potter_son_name", npc = "potter_son" },
    smith = { name = "smith_name", npc = "smith" }, neighbour = { name = "neighbour_name", npc = "neighbour" },
    watcher = { name = "watcher_name", npc = "watcher" }, keeper = { name = "keeper_name", npc = "keeper" },
    potter = { name = "potter_name", npc = "kiln_potter" }, glass = { name = "glassblower_name", npc = "glassblower" },
    elder = { name = "elder_name", npc = "elder" },
  },
  scripts = {
    talk_nurse = function(p)
      p.speaker("nurse"); p.say("nurse_hello")
      if p.yesno("nurse_rest") then p.heal(); p.say("nurse_rested") else p.say("nurse_bye") end
    end,
    talk_clerk = function(p)
      p.speaker("clerk"); p.say("clerk_hello")
      if p.mart then p.mart(3) end
      p.speaker("clerk"); p.say("clerk_bye")
    end,
    talk_warden = function(p)
      p.speaker("warden")
      if not p.flag("visited") then p.setFlag("visited", true); p.say("warden_first") else p.say("warden_again") end
    end,
    talk_kid = line("kid", "kid"),
    talk_hiker = line("hiker", "hiker"),
    talk_potter_son = line("son", "potter_son"),
    talk_smith = line("smith", "smith"),
    talk_neighbour = line("neighbour", "neighbour"),
    talk_keeper = line("keeper", "keeper"),
    talk_watcher = function(p)
      p.speaker("watcher"); p.say("watcher")
    end,
    talk_glassblower = line("glass", "glassblower"),
    -- the potter gives CHARCOAL (the disc's hold item 215, by number) once
    talk_potter = function(p)
      p.speaker("potter")
      if p.flag("potter_gift") then p.say("potter_after"); return end
      p.say("potter_hello")
      p.speaker(nil)
      if p.giveItem(215, 1) then p.setFlag("potter_gift", true) end
      p.speaker("potter"); p.say("potter_gift")
    end,
    -- the elder: the town's tale; a FIRE STONE (item 95) for a trainer who has seen the view from the stone
    talk_elder = function(p)
      p.speaker("elder")
      if not p.flag("heard_elder") then p.say("elder_tale"); p.setFlag("heard_elder", true) else p.say("elder_again") end
      if not p.flag("elder_gift") then
        if p.flag("saw_view") then
          p.say("elder_gift_line")
          p.speaker(nil)
          if p.giveItem(95, 1) then p.setFlag("elder_gift", true) end
        else p.say("elder_hint") end
      end
    end,
    -- the VIEWPOINT: the camera looks up at the volcano (its crater glow, the plume), then back
    viewpoint = function(p)
      if not p.yesno("view_ask") then return end
      p.lock()
      p.camera({ yaw = 0, pitch = 7, dist = 40 }) -- (the field keeps the pitch >= 0.12 rad: ~7 deg down, the lowest it looks)
      p.wait(1.2)
      p.say("view_line")
      p.setFlag("saw_view", true)
      p.cameraReset()
      p.unlock()
    end,
  },
}
