-- COLOSSEUM+ LEGENDS round 31: SHADOW RAIDS (post-game; COLOSSEUM_PLUS.md 19.42m; the approved idea list's ONLINE CO-OP SHADOW RAIDS).
-- The RAID BEACON on CINDERSTEP's middle terrace (rooms/cinderstep.lua): its lobby (plus/raid/RaidDen) - today's Shadow boss,
-- the snag rule, the co-op team called, START; RUI's first look at it.
local OPEN = { credits = true }
return {
  kind = "quest",
  id = "raid",
  title = "Shadow Raids",
  type = "side",
  chapter = "E12",
  offer = OPEN,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:cinderstep", x = 64, z = 84, label = "raid.where" },
  giver = "beacon",
  flags = { "seen", "done" },
  speakers = { rui = { name = "rui_name" } },
  steps = {
    { id = "seen", text = "step_seen", flag = "seen", where = { room = "plus:cinderstep", x = 64, z = 84 } },
  },
  scripts = {
    beacon = function(p)
      if not p.flag("seen") then
        p.setFlag("seen"); p.setQuest("active")
        p.speaker(nil); p.say("beacon_1")
        p.speaker("rui"); p.say("rui_beacon")
        p.speaker(nil); p.say("beacon_2")
      end
      local b = p.raidBoss and p.raidBoss()
      if b then p.speaker(nil); p.say("beacon_today", { mon = b.name, lv = b.level }) end
      if p.raidBeacon then p.raidBeacon() end
    end,
  },
}