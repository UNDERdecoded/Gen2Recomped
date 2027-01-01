-- COLOSSEUM+ DA1 (user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests that need to be done, etc special caves
-- and rare pokemon in there"): side quest "Three Lanterns", SABLE DEEP (R1).
-- THE LANTERN REST (rooms/da_inn1, da_inn2): a caravan inn the storm swallowed. MIRREN keeps three lanterns for three travellers the
-- wind took: BRAM (shut in the old cistern by sand raiders; water puzzle), IVY (up in the HOWLING TEMPLE, rooms/da_wind1; the four winds),
-- TARN (out by the sand-skiff; he needs the inn's cold water first). In the temple's open crown (da_wind2): the raiders' chief VARGA, then the
-- one-off FLYGON whose wings make the storm sing (encounters/da1 `flygon`; knocked out or left, it comes back).
local OPEN = { flag = "desert.goggles" }
local function home(p)
  if p.flag("bram") and p.flag("ivy") and p.flag("tarn") and not p.flag("allhome") then p.setFlag("allhome") end
end
return {
  kind = "quest",
  id = "da1",
  title = "Three Lanterns",
  type = "side",
  offer = OPEN,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r1", x = 2424, z = 8560, label = "da1.where" },
  giver = "mirren",
  flags = { "asked", "bram", "ivy", "tarn", "allhome", "water", "sluice", "winds", "drift", "beat_varga", "flygon", "fly_rest", "gift", "done" },
  speakers = { mirren = { name = "mirren_name", npc = "da_mirren" }, bram = { name = "bram_name", npc = "da_bram" }, ivy = { name = "ivy_name", npc = "da_ivy" }, tarn = { name = "tarn_name", npc = "da_tarn" },
    varga = { name = "varga_name", npc = "da_varga" }, guest1 = { name = "guest1_name", npc = "da_guest1" }, guest2 = { name = "guest2_name", npc = "da_guest2" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:da_inn1" } },
    { id = "bram", text = "step_bram", flag = "bram", where = { room = "plus:da_inn2" } },
    { id = "tarn", text = "step_tarn", flag = "tarn", where = { room = "plus:road_r1", x = 2372, z = 9330 } },
    { id = "ivy", text = "step_ivy", flag = "ivy", where = { room = "plus:da_wind1" } },
    { id = "home", text = "step_home", flag = "done", where = { room = "plus:da_inn1" } },
  },
  adds = {
    {
      id = "da1", road = "plus:road_r1",
      flats = { { id = "da_inn", x = 2560, z = 8560, r = 200, ramp = 240, y = -8, road = false }, { id = "da_wind", x = 3060, z = 11560, r = 170, ramp = 220, y = 76, road = false } },
      doors = {
        { id = "to_da_inn1", x = 2446, z = 8560, r = 15, to = { room = "plus:da_inn1", entry = 1 }, back = { 2408, 8560, 270 }, backFor = { room = "plus:da_inn1", door = "inn_out" } },
        { id = "to_da_wind1", x = 2944, z = 11560, r = 15, to = { room = "plus:da_wind1", entry = 1 }, back = { 2902, 11560, 270 }, backFor = { room = "plus:da_wind1", door = "win_out" } },
      },
      decor = {
        { "desert2.buried_inn", 2560, 8560, 270, 1, far = 5000 }, { "desert2.wind_temple", 3060, 11560, 270, 1, far = 6000 },
        -- the lost caravan's trail, from the wall of the storm to the inn's gate
        { "lights.barrel_lantern", 2424, 8512, 0, 1.2 }, { "lights.barrel_lantern", 2424, 8608, 0, 1.2 }, { "original3.signpost_old", 2380, 8486, 270, 1.3 },
        { "outskirt.wagon_wheel", 2240, 8640, 20, 1 }, { "camp1.cargo", 2190, 8480, 250, 0.9 }, { "interiors.crate_pair_dark", 2110, 8620, 40, 1 }, { "original3.bones", 2070, 8520, 270, 1.2 },
        { "outskirt.wagon_wheel", 1990, 8700, 300, 1 }, { "original2.produce_crates", 2300, 8420, 270, 1 },
        -- a palm hollow north of it: the last of the caravan's water
        { "original.palm_short", 2880, 8060, 0, 1.3 }, { "original.palm_short", 2950, 8110, 60, 1.1 }, { "original2.palm_short_v2", 2830, 8130, 0, 1.2 }, { "desert.rock_flat_b", 2890, 8110, 0, 1.6, solid = false },
        { "original3.dry_grass", 2860, 8100, 0, 1.3, solid = false }, { "original3.dry_grass", 2930, 8060, 0, 1.2, solid = false }, { "original3.cactus_saguaro", 2990, 8030, 0, 1.2 },
        -- TARN's shelter by the sand-skiff
        { "original.camp_tent", 2330, 9390, 300, 1 }, { "original.campfire", 2350, 9290, 0, 1 },
        -- the pilgrims' way up to the temple: broken pillars, torn banners
        { "original3.ruin_column", 2880, 11480, 0, 1.7 }, { "original3.ruin_column", 2880, 11640, 0, 1.4 }, { "original3.ruin_column", 2770, 11470, 0, 1.2 }, { "original3.ruin_column", 2770, 11650, 0, 1.6 },
        { "original3.ruin_column", 2650, 11480, 0, 1.5 }, { "original3.ruin_column", 2650, 11640, 0, 1.0 }, { "original3.lantern_post", 2900, 11440, 270, 1.4 }, { "original3.lantern_post", 2900, 11680, 270, 1.4 },
        { "desert.rock_ledge", 2540, 11560, 270, 1.0 }, { "lights.barrel_lantern", 2920, 11510, 0, 1.2 }, { "lights.barrel_lantern", 2920, 11610, 0, 1.2 },
        -- a wind-worn gate standing alone in the sand
        { "desert.rock_arch", 2620, 10280, 270, 1.4 }, { "desert.rock_stack", 2560, 10180, 270, 1.4 }, { "desert.rock_stack", 2560, 10390, 270, 1.2 },
      },
      npcs = {
        { id = "da_tarn", char = 12, x = 2372, y = 0, z = 9330, f = 270, talk = "da1.talk_tarn", name = "da1.tarn_name", when = { flag = "da1.tarn", is = false } },
      },
    },
  },
  scripts = {
    talk_mirren = function(p)
      p.speaker("mirren")
      if p.flag("done") then
        p.say("mirren_after")
        if p.yesno("mirren_rest") then p.heal(); p.say("mirren_rested") end
        return
      end
      if not p.flag("asked") then p.say("mirren_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if p.flag("allhome") then
        p.say("mirren_thanks"); p.giveItem(189, 1); p.giveItem(68, 2)
        p.setFlag("done"); p.setQuest("done"); p.speaker("mirren"); p.say("mirren_door")
        return
      end
      p.say("mirren_wait")
      if p.yesno("mirren_rest") then p.heal(); p.say("mirren_rested") end
    end,
    talk_guest1 = function(p) p.speaker("guest1"); p.say(p.flag("done") and "guest1_after" or "guest1_line") end,
    talk_guest2 = function(p)
      p.speaker("guest2"); p.say("guest2_line")
      if not p.flag("gift") then p.setFlag("gift"); p.say("guest2_gift"); p.giveItem(3, 5) end
    end,
    well = function(p)
      p.speaker(nil); p.say("well_look")
      if p.flag("asked") and not p.flag("water") and not p.flag("tarn") then p.setFlag("water"); p.say("well_fill") end
    end,
    cistern_mark = function(p) p.speaker(nil); p.say("cistern_mark") end,
    talk_bram = function(p)
      p.speaker("bram"); p.say("bram_found")
      if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
      p.fade("out", 0.4); p.setFlag("bram"); home(p); p.wait(0.3); p.fade("in", 0.4)
      p.speaker(nil); p.say("bram_gone")
    end,
    talk_bram_home = function(p) p.speaker("bram"); p.say("bram_home") end,
    talk_ivy = function(p)
      p.speaker("ivy"); p.say("ivy_found")
      if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
      p.fade("out", 0.4); p.setFlag("ivy"); home(p); p.wait(0.3); p.fade("in", 0.4)
      p.speaker(nil); p.say("ivy_gone")
    end,
    talk_ivy_home = function(p) p.speaker("ivy"); p.say(p.flag("flygon") and "ivy_home_song" or "ivy_home") end,
    talk_tarn = function(p)
      p.speaker("tarn")
      if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
      if not p.flag("water") then p.say("tarn_thirst"); return end
      p.say("tarn_drink")
      p.fade("out", 0.4); p.setFlag("tarn"); home(p); p.wait(0.3); p.fade("in", 0.4)
      p.speaker(nil); p.say("tarn_gone")
    end,
    talk_tarn_home = function(p) p.speaker("tarn"); p.say("tarn_home") end,
    wind_tablet = function(p) p.speaker(nil); p.say("wind_tablet") end,
    talk_varga = function(p)
      if p.flag("beat_varga") then return end
      p.speaker("varga"); p.say("varga_intro")
      if p.trainer("varga") ~= "won" then return end
      p.speaker("varga"); p.say("varga_leave"); p.setFlag("beat_varga")
    end,
    flygon = function(p)
      if p.flag("flygon") then return end
      p.speaker(nil)
      if p.flag("fly_rest") then p.say("flygon_rest"); return end
      p.say("flygon_see")
      if not p.yesno("flygon_ask") then return end
      p.say("flygon_go")
      local r = p.wild("flygon")
      p.speaker(nil)
      if r == "caught" then p.setFlag("flygon"); p.say("flygon_joined"); return end
      p.setFlag("fly_rest"); p.say("flygon_left")
    end,
    eye_leave = function(p) if p.flag("fly_rest") then p.setFlag("fly_rest", false) end end,
  },
}
