-- COLOSSEUM+ round 17: chapter P2 "THE LONG ROAD" - its MAIN quest (COLOSSEUM_PLUS.md 3.4 P2, 4 SQ03-SQ06, 9 #2).
-- When: after the opening, before Phenac - the gate is the first Outskirt Stand battle (disc flag 986, READ ONLY). Like
-- every interlude it is optional and never blocks the story (3.2); it stays open after Phenac if it was never started.
-- Round 18 (the user's cutscene request): in-engine scenes at the convoy (first sight, the lead truck dug out) and at the
-- relay hut (first sight) - plus/prologue/PrologueScene (p.proCam / p.proShake / p.proCamEnd).
-- Where: R1 THE LONG ROAD (plus:road_r1, ROAD r1-r9) - the SABLE DRIFT (a stranded convoy half buried west of the road a
-- little past the Stand; a sandstorm blows over it until the lead truck is dug out), the SABLE FLATS RELAY HUT (ROAD's
-- keeper; P2 builds the hut itself, its generator, its radio mast and yard) and SABLE RANCH (ROAD r2 / r6's outpost).
-- Everything placed on the road comes from prologue/P2Road (a content pass over the loaded road room, the TownLink /
-- LegendRoad way) - road units, the ground's own heights (flats where the scene needs level ground).
-- The story (ours): the STAND's road warden TESS has closed R1 - a sandstorm buried a convoy at the drift. Wes rides out,
-- digs out the lead truck (its driver HALE; SQ03 the other two), crosses the flats to the relay hut, and meets the courier
-- CORRA VELL, waiting out the storm with her cart. She shows him the old wild trail behind the hut (the first wild-trail
-- encounter: ZIGZAGOON or SANDSHREW) and gives him two POKe BALLS; she runs parcels to Phenac (chapter I1 follows there).
-- Rancher: 3.4 names "Pell (rancher)"; PELL's name already belongs to the HM05 surveyor (PLUS r11 / r12), so the Sable
-- Ranch's rancher is BRIGG (SQ05).
local OFFER = { discFlag = 986 }
return {
  kind = "quest",
  id = "p2",
  title = "The Long Road",
  type = "main",
  chapter = "P2",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "S1_out", x = 40, z = 72, label = "p2.where" },
  giver = "tess",
  flags = { "asked", "drift", "dug", "relay", "met_corra", "trail", "balls", "done" },
  speakers = {
    tess = { name = "tess_name", npc = "p2_tess" },
    hale = { name = "hale_name", npc = "p2_hale" },
    corra = { name = "corra_name", npc = "p2_corra" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "S1_out", x = 40, z = 72 } },
    { id = "drift", text = "step_drift", flag = "drift", where = { room = "plus:road_r1", x = 20, z = 2520 } },
    { id = "dig", text = "step_dig", flag = "dug", where = { room = "plus:road_r1", x = 22, z = 2474 } }, -- sanddig1: the marker on the truck's drift
    { id = "relay", text = "step_relay", flag = "met_corra", where = { room = "plus:road_r1", x = 410, z = 8960 } },
    { id = "trail", text = "step_trail", flag = "trail", where = { room = "plus:road_r1", x = 540, z = 9060 } },
    { id = "done", text = "step_done", flag = "done", where = { room = "plus:road_r1", x = 410, z = 8960 } },
  },
  scripts = {
    rider_line = function(p) p.speaker(nil); p.say("rider_line") end,
    hiker_line = function(p) p.speaker(nil); p.say("hiker_line") end,
    -- TESS at the Stand's road out
    talk_tess = function(p)
      p.speaker("tess")
      if p.flag("done") then p.say("tess_after"); return end
      if p.flag("dug") then p.say("tess_open"); return end
      if p.flag("asked") then p.say("tess_wait"); return end
      p.say("tess_ask")
      p.setFlag("asked"); p.setQuest("active")
      p.say("tess_where")
    end,
    -- the drift: in sight of the convoy
    drift = function(p)
      if p.flag("drift") or not p.flag("asked") then return end
      p.setFlag("drift")
      -- SCENE (round 18): the camera rises over the buried convoy in the blowing sand
      p.lock()
      if p.proCam then p.proCam({ road = true, x = 20, z = 2520, dyaw = 25, pitch = 38, dist = 230, secs = 2.6 }); p.wait(1.2); p.proShake(0.8, 1.6) end
      p.speaker(nil); p.say("drift_first")
      if p.proCam then p.proCam({ road = true, x = 18, z = 2474, dyaw = -10, pitch = 24, dist = 90, secs = 1.6 }); p.wait(1.6) end
      p.say("drift_hint")
      if p.proCamEnd then p.proCamEnd(1.0) end
      p.unlock()
    end,
    -- HALE, the lead driver
    talk_hale = function(p)
      p.speaker("hale")
      if p.flag("dug") then p.say("hale_after"); return end
      p.say("hale_help")
    end,
    -- the lead truck's drift: dig
    dig_lead = function(p)
      if p.flag("dug") then return end
      p.speaker(nil)
      if not p.yesno("dig_ask") then return end
      p.lock()
      if p.proCam then p.proCam({ road = true, x = 30, z = 2470, dyaw = 15, pitch = 30, dist = 105, secs = 1.0 }); p.wait(0.6); p.proShake(1.6, 0.8) end -- sanddig1: framed wider (Wes and the drift)
      if p.dig then p.dig("p2_drift_hale") end -- sanddig1: Wes digs, the mound sinks away (plus/desert/SandDrift1)
      p.setFlag("dug"); p.setFlag("drift")
      p.say("dig_lead")
      if p.proCamEnd then p.proCamEnd(0.8) end
      p.unlock()
      if p.quest() ~= "active" then p.setQuest("active") end
      p.speaker("hale"); p.say("hale_thanks")
      p.speaker(nil); p.giveItem(13, 1)
    end,
    -- CORRA VELL at the relay hut
    talk_corra = function(p)
      p.speaker("corra")
      if p.flag("done") then p.say("corra_after"); return end
      if p.flag("trail") then
        p.say("corra_balls")
        p.speaker(nil); p.giveItem(4, 2)
        p.setFlag("balls"); p.setFlag("done"); p.setQuest("done")
        p.speaker("corra"); p.say("corra_bye")
        return
      end
      if p.flag("met_corra") then p.say("corra_trail_again"); return end
      p.say("corra_hello")
      p.setFlag("relay"); p.setFlag("met_corra")
      if p.quest() ~= "active" then p.setQuest("active") end
      p.say("corra_trail")
    end,
    -- the relay hut's front: the stop's first time
    relay = function(p)
      if p.flag("relay") then return end
      p.setFlag("relay")
      -- SCENE (round 18): the relay hut on the flats, its mast, CORRA at the door
      p.lock()
      if p.proCam then p.proCam({ road = true, x = 450, z = 9000, dyaw = -30, pitch = 34, dist = 200, secs = 2.6 }); p.wait(2.0) end
      p.speaker(nil); p.say("relay_first")
      if p.proCam then p.proCam({ road = true, x = 420, z = 8958, dyaw = 10, pitch = 20, dist = 70, secs = 1.4 }); p.wait(1.4) end
      p.say("relay_corra")
      if p.proCamEnd then p.proCamEnd(1.0) end
      p.unlock()
    end,
    -- the old wild trail behind the hut: the first wild-trail encounter
    trail = function(p)
      if p.flag("trail") or not p.flag("met_corra") then return end
      p.speaker(nil); p.say("trail_rustle")
      local r = p.wild("trail")
      p.setFlag("trail")
      p.speaker(nil)
      if r == "caught" then p.say("trail_caught") else p.say("trail_after") end
    end,
  },
}
