-- COLOSSEUM+ KYOGRE round 1: the KEY QUEST of LQ05 "The Tide Cave" - "The Tide Bell" -> the TIDE KEY (key item, + row 0x7E35 =
-- 0x7E30 + 5, plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys, LQ05 as built). Opens at LQ05's own gate (E5: the credits,
-- the DIVE badge (7) and GROUDON snagged - + flag lq04.snagged, read only). Giver: MERE WARDEN ISOLA (new character; a
-- disc character row by reference) at HOLLOWMERE's TIDE SHRINE. The shrine's bell rings with the tide; it has not rung
-- since divers in black suits came through the Mere Tunnel and took the bell's tongue - the TIDE KEY that the wardens
-- once used to wind the old sea-gate under the trench.
-- Round 1: ISOLA's request -> the sealed PRESSURE HATCH in the Blackwater Trench seen -> report back (the bell's tongue and
-- the sea-gate explained). Round 2: the bell puzzle (THE TIDE BELL: ring the shrine's bell at the right water - the mere
-- rises and falls with the siphon), DIVER captain's battle, the TIDE KEY, the hatch opens (LegendKeys locks the dome's
-- door then).
-- Round 2 (KYOGRE r2): THE TIDE BELL - the bell on the island answers only when the mere stands at HIGH WATER (the tunnel
-- breathes: plus/ocean/OceanRules.tide; a wrong strike only fades, ring again when the water is high - never a lock). Its
-- note carries down the tunnel: the dome's hatch-watch, LIEUTENANT VASK, comes up to the trench's hatch - beaten, he gives
-- back the bell's tongue: the TIDE KEY (lq05k.key: LegendKeys opens the dome's hatch). SCENE: THE BELL RINGS.
local function ease(p, a, b, secs)
  p.oceanScene(true)
  local steps = math.max(6, math.floor(secs * 20))
  for i = 1, steps do
    local t = i / steps
    t = t * t * (3 - 2 * t)
    p.camera({ yaw = a.yaw + (b.yaw - a.yaw) * t, pitch = a.pitch + (b.pitch - a.pitch) * t, dist = a.dist + (b.dist - a.dist) * t })
    p.wait(secs / steps)
  end
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local GATE = { all = { { credits = true }, { badges = 7 }, { flag = "lq04.snagged" } } }
return {
  kind = "quest",
  id = "lq05k",
  title = "The Tide Bell",
  type = "main",
  chapter = "E5",
  legendKeyOf = "lq05",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:hollowmere", x = 0, z = -276, label = "lq05k.where" },
  giver = "isola",
  flags = { "met", "asked", "reported", "rung", "key" },
  speakers = { isola = { name = "isola_name", npc = "lq05k_isola" }, vask = { name = "vask_name", npc = "lq05k_vask" } }, -- (kyogre3: VASK at HOLLOWMERE is npc lq05k_vask2)
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:hollowmere", x = 0, z = -276 } },
    { id = "hatch", text = "step_hatch", flag = "reported", where = { room = "plus:lq05_trench", x = 172, z = 280 } },
    { id = "bell", text = "step_bell", flag = "rung", where = { room = "plus:hollowmere", x = 0, z = -60 } },
    { id = "vask", text = "step_vask", flag = "key", where = { room = "plus:lq05_trench", x = 172, z = 250 } },
  },
  scripts = {
    talk_isola = function(p)
      p.speaker("isola")
      if not p.flag("met") then p.say("isola_intro"); p.setFlag("met") end
      local open = p.flag("lq04.snagged") and (p.badges and p.badges() or 0) >= 7
      if not open then
        if not p.flag("lq04.snagged") then p.say("isola_not_yet_groudon") end
        if (p.badges and p.badges() or 0) < 7 then p.say("isola_not_yet_badge") end
        return
      end
      if not p.flag("asked") then
        p.say("isola_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if not p.flag("reported") then
        if p.flag("lq05.hatch_seen") then
          p.say("isola_report")
          p.setFlag("reported")
        else
          p.say("isola_remind")
        end
        return
      end
      if not p.flag("rung") then p.say("isola_wait"); return end
      if not p.flag("key") then p.say("isola_after_bell"); return end
      p.say("isola_key")
      if p.quest() ~= "done" then p.setQuest("done") end
    end,
    -- THE TIDE BELL (the island): strike it; it answers only at high water
    bell = function(p)
      p.speaker(nil)
      if not p.flag("reported") then p.say("bell_look"); return end
      if p.flag("rung") then p.say("bell_rung"); return end
      local phase = p.oceanTide and p.oceanTide() or "low"
      p.say("bell_water_" .. tostring(phase))
      if not p.yesno("bell_ask") then return end
      if phase ~= "high" then
        sound(p, 0x24)
        p.say("bell_dull")
        return
      end
      -- SCENE: THE BELL RINGS - the bell and ISOLA on the island, then high over the mere as the note runs out and down
      p.lock(); p.sceneBars(true)
      p.sceneCam({ on = { "s_bell", "lq05k_isola" }, frame = "two", from = 35, elev = 14 }); p.wait(0.4) -- scenes2: the bell lamp and ISOLA beside it (subjects, not a point by the shrine wall)
      sound(p, 0x3CA)
      p.sceneShake(1.2, 1.2)
      p.sceneCam({ eye = { 0, 220, 300 }, at = { 0, 0, 60 }, secs = 3.0 }); p.wait(3.05)
      p.say("bell_rings")
      p.setFlag("rung")
      p.sceneCam({ on = "lq05k_isola", with = "s_bell", frame = "two", from = 330, elev = 12, secs = 1.6 }); p.wait(1.65) -- scenes2: ISOLA speaks by the bell
      p.speaker("isola")
      p.say("isola_bell")
      p.speaker(nil)
      p.sceneEnd(0.8); p.wait(0.9); p.sceneBars(false)
      p.unlock()
    end,
    -- LIEUTENANT VASK at the trench's hatch: the battle; the TIDE KEY
    talk_vask = function(p)
      p.speaker("vask")
      if p.flag("key") then p.say("vask_after"); return end
      p.say("vask_intro")
      local r = p.trainer("vask")
      if r ~= "won" then return end
      p.speaker("vask")
      p.say("vask_beaten")
      p.speaker(nil)
      p.setFlag("key")
      p.say("got_key")
    end,
    -- kyogre3: VASK at HOLLOWMERE (held by the wardens) while his MILOTIC is still a Shadow - the rematch until it's snagged
    talk_vask2 = function(p)
      p.speaker("vask")
      if p.flag("shadow.snag_sh100") or p.flag("shadow.reissued_sh100") then p.say("vask2_done"); return end
      p.say("vask2_ask")
      if not p.yesno("vask2_fight") then return end
      local r = p.trainer("vask2")
      if r ~= "won" then return end
      p.speaker("vask")
      p.say(p.flag("shadow.snag_sh100") and "vask2_snagged" or "vask2_again")
    end,
  },
}
