-- COLOSSEUM+ LEGENDS round 11: side quest SQ40 "Last Locomotive" (COL, chapter I7; COLOSSEUM_PLUS.md 4). HENNICK's old SHUNTER
-- has stood in the engine shed since the line closed; three parts went missing - the COUPLING PIN (on the platform, by the
-- edge), the STEAM VALVE (the shed's workbench) and the HEADLAMP (down in B4's siding). With all three, once the line is
-- clear (I7 done), Hennick gets her running: the shunter waits on the platform road and runs WES along the FREIGHT LINE -
-- the line's FAST TRAVEL: the platform -> PYRITE TOWN / THE UNDER / the OUTSKIRT STAND (room changes by p.warp).
local function part(n)
  return function(p)
    if p.flag("part" .. n) then p.speaker(nil); p.say("part_gone"); return end
    if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
    p.setFlag("part" .. n); p.speaker(nil); p.say("got_part" .. n)
  end
end
return {
  kind = "quest",
  id = "sq40",
  title = "Last Locomotive",
  type = "side",
  chapter = "I7",
  offer = { flag = "i7.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i7_shed", x = -96, z = -25, label = "sq40.where" },
  giver = "hennick",
  flags = { "asked", "part1", "part2", "part3", "done" },
  speakers = { hennick = { name = "hennick_name", npc = "i7_hennick" } },
  steps = {
    { id = "part1", text = "step_part1", flag = "part1", where = { room = "plus:i7_platform", x = -70, z = -88 } },
    { id = "part2", text = "step_part2", flag = "part2", where = { room = "plus:i7_shed", x = -110, z = 50 } },
    { id = "part3", text = "step_part3", flag = "part3", where = { room = "plus:i7_b4", x = -60, z = 128 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:road_r4", x = -370, z = 1960 } },
  },
  roadAdds = {
    room = "plus:road_r4",
    triggers = {
      { id = "sq40_hand_in", x = -372, z = 1944, w = 24, d = 12, script = "sq40.hand_in",
        when = { all = { { flag = "sq40.part1" }, { flag = "sq40.part2" }, { flag = "sq40.part3" }, { flag = "i7.done" }, { flag = "sq40.done", is = false } } } },
    },
  },
  scripts = {
    part1 = part(1), part2 = part(2), part3 = part(3),
    hand_in = function(p)
      if p.flag("done") or not (p.flag("part1") and p.flag("part2") and p.flag("part3")) then return end
      p.speaker("hennick")
      p.say("hennick_parts")
      p.setFlag("done"); p.setQuest("done")
      p.speaker(nil); p.say("line_open")
    end,
    -- the FREIGHT LINE: the shunter on the platform road
    ride = function(p)
      p.speaker(nil)
      if not p.flag("done") then return end
      p.say("ride_look")
      local i = p.choose("ride_where", { "PYRITE TOWN", "THE UNDER", "OUTSKIRT STAND", "NOT NOW" })
      if i == 1 then p.fade("out", 0.4); p.warp("M2_out", 1); p.fade("in", 0.4)
      elseif i == 2 then p.fade("out", 0.4); p.warp("M4_out", 1); p.fade("in", 0.4)
      elseif i == 3 then p.fade("out", 0.4); p.warp("S1_out", 1); p.fade("in", 0.4) end
    end,
  },
}
