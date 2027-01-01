-- COLOSSEUM+ DA1 (user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests that need to be done, etc special caves
-- and rare pokemon in there"): side quest "The Quiet Bells", SALTGLARE DEEP (R6).
-- THE SALT NAVE (rooms/da_salt1): a cave like a cathedral, three bronze bells crusted with salt. PELL, the last bell keeper, wants to hear
-- them once more. The east bell's clapper was taken by salt cutters (beat FERRIN); a verse on the wall gives the order. Rung right, the
-- gate opens to THE STILL LAKE (da_salt2), where the one-off MILOTIC answers (encounters/da2 `milotic`; it always comes back).
local OPEN = { flag = "desert.goggles" }
local ORDER = { "n", "w", "e" }
local function bell(p, k)
  p.speaker(nil)
  if p.flag("rung") then p.say("bell_after"); return end
  if k == "e" and not p.flag("clapper") then
    if p.flag("beat_cutter1") then p.setFlag("clapper"); p.say("clapper_back") else p.say("bell_mute") end
    if not p.flag("clapper") then return end
  end
  if not p.yesno("bell_ask") then return end
  local at = p.flag("s2") and 3 or p.flag("s1") and 2 or 1
  if p.sceneShake then p.sceneShake(0.5, 0.4) end
  p.say("bell_" .. k)
  if ORDER[at] ~= k then
    p.setFlag("s1", false); p.setFlag("s2", false); p.say("bell_wrong"); return
  end
  if at == 1 then p.setFlag("s1"); p.say("bell_one"); return end
  if at == 2 then p.setFlag("s2"); p.say("bell_two"); return end
  p.setFlag("rung")
  if p.sceneShake then p.sceneShake(1.2, 1.0) end
  p.say("bell_all")
end
return {
  kind = "quest",
  id = "da2",
  title = "The Quiet Bells",
  type = "side",
  offer = OPEN,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r6", x = -3060, z = 10640, label = "da2.where" },
  giver = "pell",
  flags = { "asked", "beat_cutter1", "clapper", "s1", "s2", "rung", "lake_seen", "milotic", "milo_rest", "done" },
  speakers = { pell = { name = "pell_name", npc = "da_pell" }, ferrin = { name = "cutter1_name", npc = "da_cutter1" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:da_salt1" } },
    { id = "clapper", text = "step_clapper", flag = "clapper", where = { room = "plus:da_salt1" } },
    { id = "ring", text = "step_ring", flag = "rung", where = { room = "plus:da_salt1" } },
    { id = "lake", text = "step_lake", flag = "lake_seen", where = { room = "plus:da_salt2" } },
    { id = "tell", text = "step_tell", flag = "done", where = { room = "plus:da_salt1" } },
  },
  adds = {
    {
      id = "da2", road = "plus:road_r6",
      flats = { { id = "da_salt", x = -3130, z = 10640, r = 170, ramp = 220, y = 78, road = false } },
      doors = {
        { id = "to_da_salt1", x = -3090, z = 10640, r = 16, to = { room = "plus:da_salt1", entry = 1 }, back = { -3040, 10640, 90 }, backFor = { room = "plus:da_salt1", door = "nave_out" } },
      },
      decor = {
        -- the nave from outside: a cave mouth in salt rock under a crown of salt spires
        { "road_rh2.cave_mouth_salt", -3130, 10640, 90, 1.5, far = 5000 }, { "desert2.salt_organ", -3240, 10640, 90, 1.5, far = 6000 }, { "desert2.salt_organ", -3190, 10520, 60, 0.9, far = 4000 }, { "desert2.salt_organ", -3190, 10760, 120, 0.9, far = 4000 },
        { "desert2.salt_column", -3060, 10560, 0, 0.9 }, { "desert2.salt_column", -3060, 10720, 40, 0.8 }, { "lights.barrel_lantern", -3052, 10606, 0, 1.2 }, { "lights.barrel_lantern", -3052, 10674, 0, 1.2 }, { "original3.signpost_old", -3010, 10590, 90, 1.2 },
        -- salt thrown up through the pan, in rows, like the ribs of something
        { "desert2.salt_organ", -2620, 10420, 90, 0.5 }, { "desert2.salt_column", -2560, 10330, 0, 0.7 }, { "desert2.salt_column", -2680, 10510, 90, 0.6 }, { "desert2.salt_organ", -2880, 11180, 80, 0.6 }, { "desert2.salt_column", -2830, 11080, 0, 0.8 }, { "desert2.salt_column", -2930, 11290, 60, 0.7 },
        -- the cutters' camp: blocks cut and stacked, a cart, a fire
        { "original.camp_tent", -2700, 11600, 90, 1.1 }, { "camp1.cargo", -2780, 11660, 60, 0.9 }, { "original.campfire", -2650, 11660, 0, 1 }, { "outskirt.wagon_wheel", -2740, 11720, 0, 1 }, { "camp1.rack", -2790, 11560, 90, 0.9 }, { "interiors.crate_pair_dark", -2640, 11560, 30, 1 },
      },
    },
  },
  scripts = {
    talk_pell = function(p)
      p.speaker("pell")
      if p.flag("done") then p.say("pell_after"); return end
      if not p.flag("asked") then p.say("pell_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if p.flag("lake_seen") then
        p.say("pell_thanks"); p.giveItem(68, 3); p.giveItem(111, 1); p.setFlag("done"); p.setQuest("done")
        p.speaker("pell"); p.say("pell_hint"); return
      end
      p.say(p.flag("rung") and "pell_rung" or p.flag("clapper") and "pell_verse" or "pell_wait")
    end,
    bell_w = function(p) bell(p, "w") end,
    bell_e = function(p) bell(p, "e") end,
    bell_n = function(p) bell(p, "n") end,
    verse = function(p) p.speaker(nil); p.say("verse") end,
    milotic = function(p)
      p.speaker(nil)
      if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
      if p.flag("milo_rest") then p.say("milotic_rest"); return end
      p.say("milotic_see"); p.setFlag("lake_seen")
      if not p.yesno("milotic_ask") then return end
      local r = p.wild("milotic")
      p.speaker(nil)
      if r == "caught" then p.setFlag("milotic"); p.say("milotic_joined"); return end
      p.setFlag("milo_rest"); p.say("milotic_left")
    end,
    lake_leave = function(p) if p.flag("milo_rest") then p.setFlag("milo_rest", false) end end,
  },
}
