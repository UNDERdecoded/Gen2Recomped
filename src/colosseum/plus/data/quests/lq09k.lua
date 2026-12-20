-- COLOSSEUM+ RAYQUAZA round 1: the KEY QUEST of LQ09 "Tethered Sky" - "The Sky Chart" -> the GALE KEY (key item, + row
-- 0x7E39 = 0x7E30 + 9, plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys, 31).
-- Opens at LQ09's gate (section 8: E6, "Groudon purified + Kyogre snagged") and with the lead KYOGRE r3's "The Drowned
-- Choir" leaves for it (choir.lead_lq09: the founders' SKY CHART names the ROOST above HIGHMESA). E6's own chapter (the
-- elders' three trials) is not built: the gate reads the credits + LQ04 done with GROUDON's sealed heart OPENED
-- (light.sealed_groudon - "purified" as the LIGHT line counts it: LightDepths.isOpened, the seal broken; the Relic Stone
-- finishes it like any Shadow) + KYOGRE snagged (lq05.snagged) + choir.lead_lq09. All read only.
-- Giver: ELDER ORWIN (new; eldest of the THREE ELDERS OF THE WIND, gym 8's SAYRE's elder) at the HIGHMESA TRAIL's mouth on
-- the Cipher Lab's mesa (overlays/D1_out_lq09, beside the WIND ARENA).
-- Steps: ORWIN reads the chart -> the SAND DRIFT the crew dragged into the trail's mouth (TYPE PUZZLE `sand_drift`: a
-- FLYING-type's wind; the ORRE RANGERS' loan otherwise - no soft-lock) -> SKY SCOUT VEY behind it (sight; + Shadow PIDGEOT
-- sh115) -> ORWIN hands over the GALE KEY -> the trail (door lq09_trail) climbs to HIGHMESA; LQ09 starts there.
-- MIGRATION (LegendKeys): a save already up the trail (any of LQ09's keep flags) has the key without this quest.
-- rayquaza2: E6 HIGHMESA "The Elders' Trials" (quests/e6) now comes first and sets what this quest reads: e6.done (its own gate is the
-- credits + lq05.snagged + choir.lead_lq09). Round 1's LQ04 / GROUDON terms (fixtured on KYOGRE's line) are dropped here: the
-- elders' TRIAL OF THE LIGHT stands for "Light proven" (COLOSSEUM_PLUS.md 31.6).
local GATE = { all = { { credits = true }, { flag = "e6.done" }, { flag = "lq05.snagged" }, { flag = "choir.lead_lq09" } } }
local KEPT = { all = { { flag = "lq09.asked", is = false }, { flag = "lq09.done", is = false } } }
return {
  kind = "quest",
  id = "lq09k",
  title = "The Sky Chart",
  type = "main",
  chapter = "E6",
  legendKeyOf = "lq09",
  offer = { all = { GATE, KEPT } },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "D1_out", x = -138, z = 148, label = "lq09k.where" },
  giver = "orwin",
  flags = { "asked", "cleared", "key", "told", "migrated" },
  speakers = { orwin = { name = "orwin_name", npc = "lq09_orwin" }, vey = { name = "vey_name", npc = "lq09_vey" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "D1_out", x = -138, z = 148 } },
    { id = "drift", text = "step_drift", flag = "cleared", where = { room = "D1_out", x = -166, z = 118 } },
    { id = "vey", text = "step_vey", flag = "beat_vey", where = { room = "D1_out", x = -172, z = 138 } },
    { id = "key", text = "step_key", flag = "key", where = { room = "D1_out", x = -138, z = 148 } },
  },
  typePuzzles = {
    { id = "drift", wired = true, obstacle = "lq09_drift", type = "FLYING", room = "D1_out", at = "the HIGHMESA TRAIL's mouth",
      what = "a FLYING-type POKeMON's wind scours away the sand drift the sky crew dragged into the trail", alt = "no FLYING type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
  },
  scripts = {
    talk_orwin = function(p)
      p.speaker("orwin")
      if not p.flag("asked") then
        p.say(p.flag("e6.done") and "orwin_intro_e6" or "orwin_intro") -- rayquaza2: after E6 the elders know Wes
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if p.flag("key") then p.say("orwin_after"); return end
      if not p.flag("cleared") then p.say("orwin_wait"); return end
      if not p.flag("beat_vey") then p.say("orwin_vey"); return end
      p.lock()
      p.say("orwin_key")
      p.setFlag("key")
      p.speaker(nil)
      p.say("got_key")
      p.setQuest("done")
      -- a short scene on the trail's mouth: the rock arch, then up the trail to the wind-gate (shots on subjects)
      if p.shot then
        p.sceneBars(true)
        p.shot({ on = "lq09_arch", frame = "wide", from = 60, elev = 24, secs = 1.2, hold = 0.3 })
        p.shot({ on = "lq09_trail", frame = "medium", from = 40, elev = 30, secs = 1.2, hold = 0.2 })
        p.say("key_turns")
        p.sceneEnd(0.8); p.wait(0.85); p.sceneBars(false)
      else
        p.say("key_turns")
      end
      p.unlock()
    end,
    -- the trail's gate before the key
    shut = function(p) p.speaker(nil); p.say("trail_shut") end,
  },
}
