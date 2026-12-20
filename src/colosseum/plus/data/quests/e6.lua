-- COLOSSEUM+ RAYQUAZA round 2: chapter E6 HIGHMESA - its MAIN quest "The Elders' Trials" (COLOSSEUM_PLUS.md 3.5 E6, 9 #16,
-- 31.6). Round 1 stood in for this chapter with LQ09's key quest alone (its gate fixtured LQ04 on KYOGRE's line); E6 now
-- comes first and LQ09's key quest "The Sky Chart" reads `e6.done`.
-- Gate: the credits + KYOGRE snagged (lq05.snagged) + the founders' SKY CHART (choir.lead_lq09, KYOGRE r3's "The Drowned
-- Choir" - which itself follows LQ05, which follows E5). ELDER ORWIN at the WIND ARENA (D1_out) sends Wes up the NOMADS'
-- WAY (a second gap in the lab fence, south of the HIGHMESA TRAIL) to the WINDWARD CAMP, where the THREE ELDERS OF THE WIND
-- test him:
--   1 THE GALE   - ELDER HALDIS in the GALE RING: a DOUBLE battle (lose = continue: retry any time).
--   2 THE LIGHT  - ELDER IVRA on the SUN DAIS: three WIND-LANTERNS on the camp's rises catch only from a LIGHT POKeMON's glow
--                  and burn out after its hold (LIGHT 30 s / RADIANT 40 s / IRIDESCENT 50 s, plus/spire/HighmesaRules);
--                  all three burning at once passes. Gift: SWABLU.
--   3 THE WIND   - ELDER ORWIN in THE SINGING CAVE: the WIND ORGAN - five stoppered mouths in a ring; a pull flips the mouth
--                  AND its two neighbours; the three LISTENING STONES give the song (EAGLE, STAG, OWL); the STILL STONE
--                  resets. Unique answer from silence: EAGLE, SERPENT, HARE (the named three do NOT make it).
-- The SKY CREW is on the plateau too: CREW SPOTTER PIP (+ Shadow FARFETCH'D sh127) on the way to the ring, CREW RAIDER RENK
-- (+ Shadow JUMPLUFF sh128) at the herd's grove, CREW DIGGER NELL (+ Shadow NINJASK sh129) surveying the cave.
-- THE COUNCIL: the three elders in the cave's heart -> e6.done (ULTRA BALL x5, FULL RESTORE x2, PP UP), the ICE VAULT lead
-- (e6.icevault, E7's), HERDER CORRA's TROPIUS. Then ORWIN by the trail reads the SKY CHART (lq09k).
-- Never a soft-lock: HALDIS can be fought again after a loss; the lanterns relight any time; the STILL STONE resets the organ.
-- Cutscenes (plus/scene/SceneCam, section 29): every shot on a SUBJECT of the room, once per save (its flag).
local OFFER = { all = { { credits = true }, { flag = "lq05.snagged" }, { flag = "choir.lead_lq09" } } }
local HOLES = { "EAGLE", "SERPENT", "STAG", "OWL", "HARE" }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
local function monName(p)
  local t, name = 0, nil
  if p.spireLight then t, name = p.spireLight() end
  return t or 0, name or "Your POKeMON"
end
-- a WIND-LANTERN (k = 1 south-east grove, 2 the GALE RING, 3 the north rise)
local function lantern(p, k)
  if p.flag("trial_light") then return end -- (spent: plus/ux/ObjectHints reads this guard)
  p.speaker(nil)
  if not p.flag("ivra_asked") then p.say("lantern_look"); p.say("lantern_early"); return end
  local tier, name = monName(p)
  if tier < 1 or not p.hmLantern then p.say("lantern_dark"); return end
  local was = p.flag("l" .. k)
  local _, hold, n, done = p.hmLantern(k)
  sound(p, 0x3CA)
  if done then
    p.setFlag("trial_light")
    play(p, "light_scene", {
      { on = "e6_dais_lamp", frame = "medium", from = 20, elev = 20, shake = 0.3, say = "lantern_done_light" },
      { on = "e6_ivra", frame = "two", with = "player", from = 340, secs = 1.2, who = "ivra", say = "ivra_passed" },
    })
    local got = p.givePokemon(358, 34) -- SWABLU (the disc's species row); six along: the PC
    if got then p.setFlag("swablu"); p.speaker(nil); p.say("got_swablu") else p.speaker("ivra"); p.say("ivra_full") end
    return
  end
  p.say(was and "lantern_again" or "lantern_lit", { mon = name, secs = hold, n = n })
end
-- a WIND HOLE of the organ (i = 1..5)
local function hole(p, i)
  if p.flag("trial_wind") then return end -- (spent)
  p.speaker(nil)
  local mask, singing, song = p.hmOrgan()
  local on = math.floor(mask / (2 ^ (i - 1))) % 2 == 1
  p.say("hole_look", { hole = HOLES[i], state = on and "SINGING" or "STILL" })
  if p.flag("trial_wind") then p.say("song_after"); return end
  if not p.flag("orwin_cave") then p.say("orwin_cave_wait"); return end
  if not p.yesno("hole_ask", { hole = HOLES[i] }) then return end
  local m, done = p.hmPull(i)
  sound(p, 0x44)
  local _, list = p.hmOrgan()
  p.say("hole_pulled", { list = (#list > 0) and table.concat(list, ", ") or "nothing" })
  if done then
    p.setFlag("trial_wind")
    sound(p, 0x3CA)
    play(p, "song_scene", {
      { on = "e6_hole1", frame = "medium", from = 0, elev = 24, shake = 0.8, say = "song_done" },
      { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_song" },
    })
  end
end
return {
  kind = "quest",
  id = "e6",
  title = "The Elders' Trials",
  type = "main",
  chapter = "E6",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "D1_out", x = -138, z = 148, label = "e6.where" },
  giver = "orwin",
  flags = { "asked", "arrived", "camp_scene", "beat_pip", "beat_renk", "beat_sola", "beat_haldis", "ivra_asked", "l1", "l2", "l3",
    "light_scene", "trial_light", "swablu", "cave_scene", "beat_nell", "stone1", "stone2", "stone3", "orwin_cave", "trial_wind",
    "song_scene", "council", "icevault", "tropius", "done" },
  speakers = {
    rui = { name = "rui_name" },
    orwin = { name = "orwin_name", npc = "e6_orwin" },
    haldis = { name = "haldis_name", npc = "e6_haldis" },
    ivra = { name = "ivra_name", npc = "e6_ivra" },
    corra = { name = "corra_name", npc = "e6_corra" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "D1_out", x = -138, z = 148 } },
    { id = "camp", text = "step_camp", flag = "arrived", where = { room = "plus:e6_camp", x = 0, z = 190 } },
    { id = "gale", text = "step_gale", flag = "beat_haldis", where = { room = "plus:e6_camp", x = -176, z = -10 } },
    { id = "light", text = "step_light", flag = "trial_light", where = { room = "plus:e6_camp", x = 176, z = -10 } },
    { id = "wind", text = "step_wind", flag = "trial_wind", where = { room = "plus:e6_cave", x = 0, z = -150 } },
    { id = "council", text = "step_council", flag = "done", where = { room = "plus:e6_cave", x = 0, z = -150 } },
  },
  scripts = {
    -- ORWIN at the WIND ARENA (the offer)
    talk_orwin = function(p)
      p.speaker("orwin")
      if p.flag("done") then p.say("orwin_done"); return end
      if not p.flag("asked") then
        play(p, nil, {
          { on = "e6_orwin", frame = "two", with = "player", from = 20, who = "orwin", say = "orwin_intro" },
          { on = "e6_way_cairn", frame = "medium", from = 30, elev = 20, secs = 1.4, who = "orwin", say = "orwin_wait" },
        })
        p.setFlag("asked")
        if p.quest() ~= "active" then p.setQuest("active") end
        return
      end
      p.say("orwin_wait")
    end,
    -- the WINDWARD CAMP: the arrival scene (the camp, the Spire far north, the three places)
    camp_in = function(p)
      if not p.flag("arrived") then p.setFlag("arrived") end
      play(p, "camp_scene", {
        { on = "e6_hearth", frame = "wide", from = 0, elev = 26, say = "camp_arrive" },
        { on = "spire", frame = "wide", from = 0, elev = 6, secs = 2.4, say = "camp_spire" },
        { on = "e6_ring_stone", frame = "medium", from = 30, elev = 20, secs = 1.4 },
        { on = "e6_dais_lamp", frame = "medium", from = 330, elev = 20, secs = 1.4, say = "camp_elders" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_camp" },
      }, { title = "e6.title_camp" })
    end,
    rest = function(p) p.speaker(nil); if p.yesno("rest_ask") then p.heal(); p.say("rest_done") end end,
    -- TRIAL 1: THE GALE
    talk_haldis = function(p)
      p.speaker("haldis")
      if p.flag("beat_haldis") then p.say("haldis_after"); return end
      play(p, nil, { { on = { "e6_haldis", "player" }, frame = "two", from = 340, who = "haldis", say = "haldis_intro" } })
      if not p.yesno("haldis_ask") then p.say("haldis_no"); return end
      local r = p.trainer("haldis")
      p.speaker("haldis")
      if r ~= "won" then p.say("haldis_lost"); return end
      p.setFlag("beat_haldis")
      p.say("haldis_beaten")
    end,
    -- TRIAL 2: THE LIGHT
    talk_ivra = function(p)
      p.speaker("ivra")
      if p.flag("trial_light") then
        if not p.flag("swablu") then
          local got = p.givePokemon(358, 34)
          if got then p.setFlag("swablu"); p.speaker(nil); p.say("got_swablu") else p.say("ivra_full") end
          return
        end
        p.say("ivra_after"); return
      end
      if not p.flag("beat_haldis") then p.say("haldis_after"); return end
      if not p.flag("ivra_asked") then
        play(p, nil, {
          { on = { "e6_ivra", "player" }, frame = "two", from = 20, who = "ivra", say = "ivra_intro" },
          { on = "e6_lantern1", frame = "medium", from = 10, elev = 18, secs = 1.4 },
          { on = "e6_lantern2", frame = "medium", from = 350, elev = 18, secs = 1.4 },
          { on = "e6_lantern3", frame = "medium", from = 340, elev = 18, secs = 1.4 },
        })
        p.setFlag("ivra_asked")
        local t = monName(p)
        if t < 1 then p.speaker("ivra"); p.say("ivra_cold") end
        return
      end
      local t = monName(p)
      p.say(t < 1 and "ivra_cold" or "ivra_wait")
    end,
    lantern1 = function(p) return lantern(p, 1) end,
    lantern2 = function(p) return lantern(p, 2) end,
    lantern3 = function(p) return lantern(p, 3) end,
    -- the camp's people
    talk_corra = function(p)
      p.speaker("corra")
      if p.flag("tropius") then p.say("corra_after"); return end
      if not p.flag("done") then p.say(p.flag("asked") and (p.flag("beat_renk") and "corra_wait" or "corra_intro") or "corra_intro"); return end
      p.say("corra_gift")
      local got = p.givePokemon(369, 60) -- TROPIUS (the disc's species row); six along: the PC
      if got then p.setFlag("tropius") else p.say("corra_full") end
    end,
    talk_tavi = function(p) p.speaker(nil); p.say("tavi_line") end,
    talk_maro = function(p) p.speaker(nil); p.say("maro_line") end,
    talk_sola = function(p)
      p.speaker(nil)
      if p.flag("beat_sola") then p.say("sola_after"); return end
      p.say("sola_intro")
      local r = p.trainer("sola")
      if r ~= "won" then return end
      p.setFlag("beat_sola")
      p.say("sola_beaten")
    end,
    board = function(p) p.speaker(nil); p.say("camp_board") end,
    -- THE SINGING CAVE
    cave_in = function(p)
      play(p, "cave_scene", {
        { on = "e6_cave_mouth_lamp", frame = "medium", from = 0, elev = 20, say = "cave_arrive" },
        { on = "e6_hole1", frame = "wide", from = 0, elev = 34, secs = 1.8, say = "cave_heart_see" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_cave" },
      }, { title = "e6.title_cave" })
    end,
    stone1 = function(p) p.speaker(nil); p.setFlag("stone1"); p.say("stone1") end,
    stone2 = function(p) p.speaker(nil); p.setFlag("stone2"); p.say("stone2") end,
    stone3 = function(p) p.speaker(nil); p.setFlag("stone3"); p.say("stone3") end,
    talk_orwin_cave = function(p)
      p.speaker("orwin")
      if p.flag("done") then p.say("orwin_done"); return end
      if not (p.flag("beat_haldis") and p.flag("trial_light")) then p.say("orwin_wait"); return end
      if not p.flag("orwin_cave") then
        play(p, nil, { { on = { "e6_orwin2", "player" }, frame = "two", from = 20, who = "orwin", say = "orwin_cave" } })
        p.setFlag("orwin_cave")
        return
      end
      if not p.flag("trial_wind") then p.say("orwin_cave_wait"); return end
      -- THE COUNCIL: the three elders together -> E6 done
      p.lock()
      p.setFlag("council")
      play(p, nil, {
        { on = { "e6_haldis2", "e6_ivra2" }, frame = "two", from = 0, say = "council_1" },
        { on = { "e6_orwin2", "e6_haldis2", "e6_ivra2" }, frame = "two", from = 20, secs = 1.2, who = "orwin", say = "council_2" },
        { on = "e6_hole1", frame = "medium", from = 0, elev = 30, secs = 1.4, who = "orwin", say = "council_ice" },
        { on = { "e6_orwin2", "player" }, frame = "two", from = 340, secs = 1.0, who = "orwin", say = "council_3" },
      }, { title = "e6.title" })
      p.setFlag("icevault")
      p.speaker(nil); p.say("reward")
      p.giveItem(2, 5)    -- ULTRA BALL x5
      p.giveItem(19, 2)   -- FULL RESTORE x2
      p.giveItem(69, 1)   -- PP UP
      p.setFlag("done")
      if p.quest() ~= "done" then p.setQuest("done") end
      p.say("e6_done")
      p.speaker("rui"); p.say("rui_council"); p.speaker(nil)
      p.unlock()
    end,
    hole1 = function(p) return hole(p, 1) end,
    hole2 = function(p) return hole(p, 2) end,
    hole3 = function(p) return hole(p, 3) end,
    hole4 = function(p) return hole(p, 4) end,
    hole5 = function(p) return hole(p, 5) end,
    still = function(p)
      if p.flag("trial_wind") then return end -- (spent)
      p.speaker(nil)
      if not p.flag("orwin_cave") then p.say("orwin_cave_wait"); return end
      if not p.yesno("still_ask") then return end
      p.hmStill()
      sound(p, 0x47)
      p.say("still_done")
    end,
    way_sign = function(p) p.speaker(nil); p.say("way_sign") end,
  },
}
