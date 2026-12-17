-- COLOSSEUM+ NORTHERN ICE REGION, round 1 (user request 2026-12-17: "Above AGATE on the map create a NEW AREA, which you're told
-- about AFTER BEATING THE GAME in a MAIN QUEST, that is an ICE BIOME to the NORTH of Agate"). COLOSSEUM_PLUS.md 15.23.
-- ORIGINAL data only: places, characters, models, pieces and species are the player's own disc data BY REFERENCE.
--
-- MAIN QUEST "Word from the North". GATE: the credits (the disc's post-game mark, PlusCond `credits`). A MAIL arrives from
-- HILDE, an ORRE RANGER of the old ice road (new character; the disc's female hunter row by reference): the FROSTLINE ROAD north
-- of Agate is passable again and RIMEHOLD, the outpost at its end, has gone quiet. Steps:
--   1. HILDE at Agate's bridge: she opens the road (from then on Agate's map edge offers the FROSTLINE ROAD; plus/ice/IceRegion)
--   2. on the road, the snowbound supply truck: a drift buries it - a FIRE-type POKeMON melts it (TypePuzzle `snow_pile`; the
--      ORRE RANGERS lend one when nobody can) - BRANN the driver
--   3. RIMEHOLD: WARDEN ESKA - the outpost's heat spring froze overnight; someone went into the RIMEGLASS CAVERN
--   4. the cavern: slide across the ice floor, beat the WEATHER UNIT straggler, melt the ice sealing the spring's valve (FIRE),
--      open the valve
--   5. back to ESKA (the reward); the way down (ICE freezes the meltwater channel) leads to THE DEEP RIME and the vault seal
-- `when` of the road's people / puzzles read these flags; the region itself (FLY / FAST TRAVEL) opens on the first visit.
local GATE = { credits = true }
return {
  kind = "quest",
  id = "ice",
  title = "Word from the North",
  type = "main",
  offer = GATE,
  offerHint = "offer_hint",
  where = { room = "M3_out", x = -150, z = 156, label = "ice.where" },
  giver = "hilde",
  martApi = true,
  flags = { "asked", "drift_melted", "truck_free", "met_eska", "beat_peon", "valve_thawed", "spring_on", "channel_frozen", "done",
    "visited", "vault_seen", "vault_found", "road_said" },
  speakers = {
    hilde = { name = "hilde_name", npc = "ice_hilde" }, brann = { name = "brann_name", npc = "ice_brann" },
    eska = { name = "eska_name", npc = "ice_eska" }, peon = { name = "peon_name", npc = "ice_peon" },
  },
  mails = {
    { id = "north", from = "hilde_name", subject = "mail_north_subject", body = "mail_north_body", when = GATE },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M3_out", x = -150, z = 156 } },
    { id = "truck", text = "step_truck", flag = "truck_free", where = { room = "plus:ice_road", x = 300, z = 6960 } },
    { id = "eska", text = "step_eska", flag = "met_eska", where = { room = "plus:ice_road", x = 1250, z = 12330 } },
    { id = "cave", text = "step_cave", flag = "spring_on", where = { room = "plus:ice_cave1" } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:ice_road", x = 1250, z = 12330 } },
  },
  typePuzzles = {
    { id = "drift", wired = true, obstacle = "ice_drift", type = "FIRE", room = "plus:ice_road", at = "the supply truck's lay-by",
      what = "a FIRE-type POKeMON melts the drift burying the supply truck", alt = "the ORRE RANGERS' loan POKeMON" },
    { id = "valve_ice", wired = true, obstacle = "valve_ice", type = "FIRE", room = "plus:ice_cave1", at = "the heat spring's valve",
      what = "a FIRE-type POKeMON melts the ice wall sealing the valve alcove", alt = "the ORRE RANGERS' loan POKeMON" },
    { id = "channel", wired = true, obstacle = "channel", type = "ICE", room = "plus:ice_cave1", at = "the meltwater channel",
      what = "an ICE-type POKeMON freezes the channel into a walkway down to THE DEEP RIME", alt = "the ORRE RANGERS' loan POKeMON" },
  },
  scripts = {
    talk_hilde = function(p)
      p.speaker("hilde")
      if p.flag("done") then p.say("hilde_after"); return end
      if p.flag("asked") then p.say("hilde_go"); return end
      p.say("hilde_ask")
      p.setFlag("asked")
      p.setQuest("active")
      p.speaker(nil)
      p.say("road_opened")
    end,
    talk_brann = function(p)
      p.speaker("brann")
      if p.flag("truck_free") then p.say("brann_after"); return end
      if not p.flag("drift_melted") then p.say("brann_stuck"); return end
      p.say("brann_thanks")
      p.setFlag("truck_free")
      if p.giveItem(20, 2) then p.speaker(nil); p.say("got_max_potions") end -- MAX POTION x2 (the disc's row 20)
    end,
    talk_eska = function(p)
      p.speaker("eska")
      if p.flag("done") then
        if p.flag("ice_key.key") then p.say("eska_after_key") else p.say("eska_after") end
        return
      end
      if p.flag("spring_on") then
        p.say("eska_thanks")
        p.setFlag("done")
        p.setQuest("done")
        if p.giveItem(212, 1) then p.speaker(nil); p.say("got_nevermeltice") end -- NEVERMELTICE (the disc's row 212)
        p.giveItem(19, 2)                                                          -- FULL RESTORE x2
        p.speaker("eska")
        p.say("eska_vidar")
        return
      end
      if p.flag("met_eska") then p.say("eska_wait"); return end
      if not p.flag("asked") then p.say("eska_stranger"); return end
      p.say("eska_ask")
      p.setFlag("met_eska")
    end,
    talk_peon = function(p)
      p.speaker("peon")
      if p.flag("beat_peon") then p.say("peon_after"); return end
      p.say("peon_intro")
      local r = p.trainer("peon")
      if r ~= "won" then return end
      p.speaker("peon")
      p.say("peon_beaten")
      p.setFlag("beat_peon")
    end,
    -- the heat spring's valve (plus:ice_cave1's trigger, behind the ice wall)
    valve = function(p)
      p.speaker(nil)
      if p.flag("spring_on") then p.say("valve_on"); return end
      if not p.flag("asked") then p.say("valve_rusted"); return end
      p.say("valve_look")
      if p.yesno("valve_turn") then
        p.setFlag("spring_on")
        p.say("valve_turned")
      end
    end,
    -- the ICE VAULT's seal (plus:ice_cave2) - LQ11's entrance (COLOSSEUM_PLUS.md 8: Regice, post-credits; the RIME KEY)
    vault_seal = function(p)
      p.speaker(nil)
      if not p.flag("vault_seen") then p.setFlag("vault_seen") end
      if not (p.discFlag(1144) and p.badges() >= 2) then p.say("vault_dead"); return end
      if not p.flag("ice_key.key") then p.say("vault_keyhole"); return end
      p.say("vault_awake")
      if not p.flag("vault_found") then p.setFlag("vault_found") end
    end,
    -- the cavern's sign, the road's people, the outpost's rest house and store
    cave_sign = function(p) p.speaker(nil); p.say("cave_sign_line") end,
    line_folk1 = function(p) p.say("folk1_line") end,
    line_folk2 = function(p) p.say("folk2_line") end,
    line_folk3 = function(p) p.say("folk3_line") end,
    line_folk4 = function(p) if p.flag("spring_on") then p.say("folk4_warm") else p.say("folk4_line") end end,
    line_fisher = function(p) p.say("fisher_line") end,
    rest = function(p)
      p.say("nurse_hello")
      if p.yesno("rest") then p.heal(); p.say("rested") end
      if p.yesno("save") then if p.save() then p.say("saved") else p.say("not_saved") end end
    end,
    mart = function(p)
      p.say("clerk_hello")
      if p.mart then p.mart(8) end
      p.say("clerk_bye")
    end,
  },
}
