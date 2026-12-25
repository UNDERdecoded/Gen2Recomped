-- COLOSSEUM+ RAILBIKE round 1: side quest BIKE "Grease and Gears" - BIKE TUNING (COLOSSEUM_PLUS.md 42.2). Replaces the ORE
-- SPRINGS' "recorded only" note: MECHANIC TALLY's workshop on PYRITE's plaza (overlays/M2_out_rail.lua) fits the journey
-- bike's four slots (SPEED / HANDLING / BOOST / JUMP) with the parts Wes owns (plus/railbike/BikeTune: the parts, their
-- rows in KEY ITEMS, the ride's numbers). TALLY's welcome: the HOP KIT (JUMP) + the TIME TRIALS signed up. The quest is
-- done with the two DIRT TRACK yards' parts (R1: DUNE FORKS, here; R2: KICKER SPRINGS, quest bike2) and a road's MARK
-- beaten (RACING GEARS). R1's yard is joined to the road here (roadAdds: the crate's trigger, the yard's sign; the fence,
-- the crack and the crate are drawn by BikeTune.build). Original lines (text/en/bike.lua).
local function allDone(p)
  return p.bikeOwns("dune_forks") and p.bikeOwns("kicker_springs") and p.flag("mark_beaten")
end
local function tune(p)
  while true do
    local labels, ids = p.bikeSlotLabels()
    labels[#labels + 1] = "DONE"
    local i = p.choose("which_slot", labels)
    if not i or i > #ids then return end
    local slot = ids[i]
    local plabels, keys = p.bikePartLabels(slot)
    if #keys <= 1 then p.say("no_parts", { slot = labels[i]:match("^(%a+)") })
    else
      local j = p.choose("which_part", plabels, { slot = labels[i]:match("^(%a+)") })
      if j and keys[j] ~= nil then
        if keys[j] then
          p.bikeFit(slot, keys[j])
          p.say("fitted", { part = p.bikePartName(keys[j]), slot = labels[i]:match("^(%a+)"), stats = p.bikeStats() })
        else
          p.bikeFit(slot, false)
          p.say("took_off", { slot = labels[i]:match("^(%a+)"), stats = p.bikeStats() })
        end
      end
    end
  end
end
return {
  kind = "quest",
  id = "bike",
  title = "Grease and Gears",
  type = "side",
  chapter = "I3",
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M2_out", x = -32, z = 100, label = "bike.where" }, -- townfit1: TALLY moved (was 46,126) -- townfit2: comment fixed (124 -> 126, overlays/M2_out_rail.lua)
  giver = "tally",
  flags = { "met", "trials", "yard1", "mark_beaten", "done" },
  speakers = { tally = { name = "tally_name", npc = "bike_tally" }, rui = { name = "rui_name" } },
  steps = {
    { id = "meet", text = "step_meet", flag = "met", where = { room = "M2_out", x = -32, z = 100 } },
    { id = "parts", text = "step_parts", flag = "done", where = { room = "plus:road_r1", x = 1104, z = 4000 } },
  },
  -- R1's DIRT TRACK yard (road units; BikeTune.GAPS r1_track): the crate's A trigger at the back of the yard, the sign by the gate
  roadAdds = {
    room = "plus:road_r1",
    triggers = {
      { id = "bike_yard1_crate", x = 1184, y = -1000, z = 4000, w = 12, d = 12, h = 3000, script = "bike.yard1_crate", uxHint = "item", when = { flag = "bike.yard1", is = false } },
    },
    obstacles = {
      { id = "bike_yard1_sign", kind = "sign", x = 780, y = 0, z = 3950, f = 90, look = "bike.yard_sign", piece = "original3.signpost_old", _legendSign = "bike" },
    },
  },
  scripts = {
    talk_tally = function(p)
      p.speaker("tally")
      if not p.flag("met") then
        p.say("tally_1"); p.say("tally_2")
        p.bikeGive("hop_kit")
        p.bikeFit("jump", "hop_kit")
        p.speaker("tally"); p.say("tally_3")
        p.trialSignUp()
        p.setFlag("met"); p.setQuest("active")
        if p.bikeOwns("ore_springs") then p.say("tally_springs"); p.bikeFit("handling", "ore_springs") end
      end
      if not p.flag("done") and allDone(p) then p.setFlag("done"); p.setQuest("done") end
      while true do
        local i = p.choose("tally_menu", { "TUNE THE BIKE", "TIME TRIAL BOARD", "WHERE ARE PARTS?", "BUILD A PART", "LEAVE" }, { stats = p.bikeStats() })
        if i == 4 then -- railbike2: parts built from outpost materials (IRON BAR, PLANK, GLASS)
          local labels, keys = p.bikeCraftLabels()
          local j = p.choose("craft_which", labels)
          if j and keys[j] then
            local r = p.bikeCraft(keys[j])
            if r == "short" then p.say("craft_short") elseif r == "have" then p.say("craft_have") end
          end
        elseif i == 1 then tune(p)
        elseif i == 2 then
          local lines = p.trialBoard()
          if #lines == 0 then p.say("board_empty") else
            p.say("board_head")
            for _, l in ipairs(lines) do p.say("board_line", { line = l }) end
          end
        elseif i == 3 then p.say("parts_info")
        else p.say("tally_bye"); return end
      end
    end,
    yard1_crate = function(p)
      if p.flag("yard1") then p.say("yard_empty"); return end
      p.speaker(nil)
      p.say("yard_crate")
      p.setFlag("yard1")
      p.bikeGive("dune_forks")
    end,
  },
}
