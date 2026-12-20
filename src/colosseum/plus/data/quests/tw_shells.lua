-- COLOSSEUM+ KYOGRE round 10: TIDEWRACK ATOLL side quest "Tide Pool Treasures" (ns "tw_shells"; lines in ns "tw"). PIP on the
-- beach knows the reef's three TIDE POOLS hide treasure at the lowest water - reachable only once the sluices drain the
-- lagoon (quests/tw). Search each drained pool (A on it / step in), bring the three to PIP.
local OFFER = { all = { { credits = true }, { flag = "e5.done" } } }

local function pool(k)
  return function(p)
    if p.flag("pool" .. k) then p.speaker(nil); p.say("tw.pool_empty"); return end
    if not p.flag("tw.low") then p.speaker(nil); p.say("tw.pool_dry"); return end
    p.setFlag("pool" .. k)
    if p.sound then pcall(p.sound, 0x3CA) end
    p.speaker(nil); p.say("tw.pool_found")
    local n = (p.flag("pool1") and 1 or 0) + (p.flag("pool2") and 1 or 0) + (p.flag("pool3") and 1 or 0)
    p.setVar("found", n)
    if p.quest() == nil or p.quest() == "offered" then p.setQuest("active") end
  end
end
return {
  kind = "quest",
  id = "tw_shells",
  title = "Tide Pool Treasures",
  type = "side",
  chapter = "E5",
  offer = OFFER,
  offerHint = "tw.shells_offer_hint",
  doneHint = "tw.shells_done_hint",
  giver = "pip",
  where = { room = "plus:tidewrack_atoll", x = 120, z = 560, label = "tw.where" },
  flags = { "asked", "pool1", "pool2", "pool3", "done" },
  speakers = { pip = { name = "tw.pip_name", npc = "tw_pip" } },
  steps = {
    { id = "pools", text = "tw.step_shells", flag = "pool3", where = { room = "plus:tidewrack_atoll", x = 230, z = 440 } },
    { id = "back", text = "tw.step_shells_back", flag = "done", where = { room = "plus:tidewrack_atoll", x = 120, z = 560 } },
  },
  scripts = {
    talk_pip = function(p)
      p.speaker("pip")
      if p.flag("done") then p.say("tw.pip_after"); return end
      local n = (p.flag("pool1") and 1 or 0) + (p.flag("pool2") and 1 or 0) + (p.flag("pool3") and 1 or 0)
      if n >= 3 then
        p.say("tw.pip_done")
        p.giveItem(109, 3)  -- STAR PIECE x3
        p.giveItem(110, 1)  -- NUGGET
        p.setFlag("done")
        if p.quest() ~= "done" then p.setQuest("done") end
        return
      end
      if not p.flag("asked") then p.say("tw.pip_ask"); p.setFlag("asked"); if p.quest() ~= "active" then p.setQuest("active") end; return end
      p.say("tw.pip_again")
    end,
    pool1 = pool(1), pool2 = pool(2), pool3 = pool(3),
  },
}
