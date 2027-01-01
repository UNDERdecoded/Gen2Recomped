-- COLOSSEUM+ DA1 (user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests that need to be done, etc special caves
-- and rare pokemon in there"): side quest "The Last Log", SALTGLARE DEEP (R6).
-- THE LONG MERCY (rooms/da_ship1, da_ship2): a sailing ship left behind when the desert's sea dried up. WENDA is looking for the three torn
-- pages of her great-grandfather's log before the scavengers sell the ship for planks. Something nobody can see guards the cabin (the one-off
-- KECLEON, encounters/da3 `kecleon`). The last page names a place out on the pan: the GLARE CIRCLE, where he buried what he saved.
local OPEN = { flag = "desert.goggles" }
local function page(p, n)
  if p.flag("page" .. n) then return end
  p.speaker(nil); p.setFlag("page" .. n); p.say("page" .. n)
  if p.flag("page1") and p.flag("page2") and p.flag("page3") then p.setFlag("pages"); p.say("pages_all") end
end
return {
  kind = "quest",
  id = "da3",
  title = "The Last Log",
  type = "side",
  offer = OPEN,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r6", x = -2620, z = 8700, label = "da3.where" },
  giver = "wenda",
  flags = { "asked", "page1", "page2", "page3", "pages", "cargo", "unseen", "kecleon", "kec_rest", "beat_grist", "read", "chest", "done" },
  speakers = { wenda = { name = "wenda_name", npc = "da_wenda" }, grist = { name = "grist_name", npc = "da_grist" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:da_ship1" } },
    { id = "pages", text = "step_pages", flag = "pages", where = { room = "plus:da_ship1" } },
    { id = "read", text = "step_read", flag = "read", where = { room = "plus:da_ship1" } },
    { id = "dig", text = "step_dig", flag = "chest", where = { room = "plus:road_r6", x = -2880, z = 9900 } },
    { id = "tell", text = "step_tell", flag = "done", where = { room = "plus:da_ship1" } },
  },
  adds = {
    {
      id = "da3", road = "plus:road_r6",
      flats = { { id = "da_ship", x = -2760, z = 8720, r = 210, ramp = 230, y = -48, road = false } },
      doors = {
        { id = "to_da_ship1", x = -2694, z = 8686, r = 15, to = { room = "plus:da_ship1", entry = 1 }, back = { -2650, 8686, 90 }, backFor = { room = "plus:da_ship1", door = "ship_out" } },
      },
      triggers = {
        { id = "da_dig", x = -2880, y = -57, z = 9900, w = 60, d = 60, h = 400, script = "da3.dig", when = { all = { { flag = "da3.read" }, { flag = "da3.chest", is = false } } }, uxHint = "clue" },
      },
      decor = {
        { "desert2.sand_ship", -2760, 8720, 90, 1, far = 6000 },
        -- what the sea left: an anchor, a dead reef, a rowboat, a buoy on its side
        { "original2.anchor", -2560, 8880, 60, 1.6 }, { "original2.rowboat", -2520, 8560, 40, 1.2 }, { "original2.buoy", -2470, 8790, 0, 1.2 }, { "original.coral_rock", -2600, 9010, 0, 1.6 }, { "original.coral_rock", -2680, 9050, 80, 1.2 }, { "original3.barnacle_rock", -2500, 8960, 0, 1.6 },
        { "original3.barnacle_rock", -2990, 8940, 40, 1.8 }, { "lights.barrel_lantern", -2648, 8640, 0, 1.2 }, { "lights.barrel_lantern", -2648, 8732, 0, 1.2 }, { "original2.net_rack", -2620, 8600, 90, 1 }, { "original3.bones", -2540, 8690, 60, 1.6 },
        -- an old pier that ends in nothing
        { "original2.pier", -2420, 8440, 90, 1 }, { "original2.bollard", -2370, 8400, 0, 1.4 }, { "original2.bollard", -2370, 8480, 0, 1.4 },
      },
    },
  },
  scripts = {
    talk_wenda = function(p)
      p.speaker("wenda")
      if p.flag("done") then p.say("wenda_after"); return end
      if not p.flag("asked") then p.say("wenda_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if p.flag("chest") then p.say("wenda_thanks"); p.giveItem(187, 1); p.giveItem(69, 1); p.setFlag("done"); p.setQuest("done"); return end
      if p.flag("read") then p.say("wenda_dig"); return end
      if p.flag("pages") then p.say("wenda_read"); p.setFlag("read"); return end
      p.say("wenda_wait")
    end,
    page1 = function(p) page(p, 1) end,
    page2 = function(p) page(p, 2) end,
    page3 = function(p) page(p, 3) end,
    chart = function(p) p.speaker(nil); p.say("chart") end,
    unseen = function(p)
      p.speaker(nil)
      if p.flag("kecleon") or p.flag("kec_rest") then return end
      p.say(p.flag("unseen") and "unseen_again" or "unseen_bump")
      if not p.yesno("unseen_ask") then return end
      p.say("unseen_show")
      local r = p.wild("kecleon")
      if not p.flag("unseen") and r ~= "lost" and r ~= "failed" then p.setFlag("unseen") end
      p.speaker(nil)
      if r == "caught" then p.setFlag("kecleon"); p.say("unseen_joined"); return end
      p.setFlag("kec_rest"); p.say("unseen_left")
    end,
    ship_leave = function(p) if p.flag("kec_rest") then p.setFlag("kec_rest", false) end end,
    talk_grist = function(p)
      if p.flag("beat_grist") then return end
      p.speaker("grist"); p.say("grist_intro")
      if p.trainer("grist") ~= "won" then return end
      p.speaker("grist"); p.say("grist_leave"); p.setFlag("beat_grist")
    end,
    dig = function(p)
      p.speaker(nil); p.say("dig_look")
      if not p.yesno("dig_ask") then return end
      p.say("dig_find"); p.giveItem(110, 1); p.giveItem(109, 1); p.setFlag("chest"); p.say("dig_letter")
    end,
  },
}
