-- COLOSSEUM+ UMBRAL round 3: side quest SQ62 "Going Home" (chapter E17; COLOSSEUM_PLUS.md 4 / 21.8). The core's last three
-- captives - VULPIX, MARILL, SNUBBULL - came up the lift with Wes; TAMSIN keeps them at the pump house. Word of the Works'
-- fall reaches Orre and three people come to the mesa looking for the POKeMON that were taken from them: a florist from
-- PHENAC, a mine hand from PYRITE, a weaver from AGATE (overlays/D1_out_e17.lua). Each describes theirs; Wes picks which of
-- the three to bring out (a choice of the three names) - the wrong one shakes its head and goes back to TAMSIN (ask again
-- any time: never a lock). Three returned -> done.
local MONS = { "VULPIX", "MARILL", "SNUBBULL" }
local WANT = { florist = 2, miner = 3, weaver = 1 } -- MARILL to Phenac, SNUBBULL to Pyrite, VULPIX to Agate
local GIFT = { florist = 68, miner = 69, weaver = 110 } -- RARE CANDY, PP UP, NUGGET (the disc's rows)
local function owner(p, who)
  p.speaker(who)
  if p.flag(who) then p.say(who .. "_after"); return end
  if p.quest() ~= "active" then p.setQuest("active") end
  p.say(who .. "_ask")
  local pick = p.choose("which", MONS)
  if pick ~= WANT[who] then
    p.speaker(nil); p.say("wrong", { mon = MONS[pick] or "" })
    p.speaker(who); p.say(who .. "_wrong")
    return
  end
  p.speaker(nil); p.say("right", { mon = MONS[pick] })
  p.speaker(who); p.say(who .. "_thanks")
  p.giveItem(GIFT[who], 1)
  p.setFlag(who)
  if p.flag("florist") and p.flag("miner") and p.flag("weaver") then
    p.setFlag("done"); p.setQuest("done")
    p.speaker(nil); p.say("all_home")
  end
end
return {
  kind = "quest",
  id = "sq62",
  title = "Going Home",
  type = "side",
  chapter = "E17",
  offer = { flag = "e17.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "D1_out", x = 150, z = 250, label = "sq62.where" },
  giver = "florist",
  flags = { "florist", "miner", "weaver", "done" },
  speakers = {
    florist = { name = "florist_name", npc = "sq62_florist" },
    miner = { name = "miner_name", npc = "sq62_miner" },
    weaver = { name = "weaver_name", npc = "sq62_weaver" },
  },
  steps = {
    { id = "florist", text = "step_florist", flag = "florist", where = { room = "D1_out", x = 96, z = 250 } },
    { id = "miner", text = "step_miner", flag = "miner", where = { room = "D1_out", x = 186, z = 256 } },
    { id = "weaver", text = "step_weaver", flag = "weaver", where = { room = "D1_out", x = 214, z = 236 } },
  },
  scripts = {
    talk_florist = function(p) owner(p, "florist") end,
    talk_miner = function(p) owner(p, "miner") end,
    talk_weaver = function(p) owner(p, "weaver") end,
  },
  MONS = MONS, WANT = WANT, GIFT = GIFT,
}
