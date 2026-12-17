-- COLOSSEUM+ DEX round 2: the AGATE DAY-CARE and the people of Agate Hillside (COLOSSEUM_PLUS.md 6). Not a tracked
-- quest (placeholder: no JOURNAL entry). Della (inside the house) takes and returns POKeMON, Orwin (at the yard's gate)
-- hands over the eggs and tells how the pair gets along: both through p.dc, which plus/daycare/DayCarePlus injects
-- into this quest's scripts (dayCareApi) - the Gen 3 breeding rules live in plus/daycare/DayCareRules. Original lines
-- only (text/en/daycare.lua).
local function line(sp, key) return function(p) p.speaker(sp); p.say(key) end end
return {
  kind = "quest",
  id = "daycare",
  title = "The Agate Day-Care",
  placeholder = true,
  dayCareApi = true,
  flags = { "met_orwin" },
  speakers = {
    orwin = { name = "orwin_name", npc = "orwin" }, della = { name = "della_name", npc = "della" },
    breeder = { name = "breeder_name", npc = "breeder" }, kid = { name = "kid_name", npc = "hill_kid" },
    herb = { name = "herb_name", npc = "herb_keeper" }, visitor = { name = "visitor_name", npc = "dc_visitor" },
  },
  scripts = {
    talk_orwin = function(p)
      if not p.flag("met_orwin") then p.speaker("orwin"); p.say("orwin_first"); p.setFlag("met_orwin") end
      if p.dc then p.dc.man() else p.speaker("orwin"); p.say("orwin_idle") end
    end,
    talk_della = function(p)
      if p.dc then p.dc.lady() else p.speaker("della"); p.say("della_hello") end
    end,
    talk_breeder = line("breeder", "breeder"),
    talk_kid = line("kid", "kid"),
    talk_herb = line("herb", "herb"),
    talk_visitor = line("visitor", "visitor"),
    talk_marill = function(p) p.speaker(nil); p.say("marill") end,
    talk_skitty = function(p) p.speaker(nil); p.say("skitty") end,
    talk_zigzagoon = function(p) p.speaker(nil); p.say("zigzagoon") end,
  },
}
