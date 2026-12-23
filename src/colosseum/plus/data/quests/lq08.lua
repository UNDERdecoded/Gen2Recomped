-- COLOSSEUM+ KYOGRE round 9: LQ08 "Silver in the Storm" (LUGIA; COLOSSEUM_PLUS.md 8 - the row and its story line; shadow/
-- legendaries LQ08, roster sh32). Gate: E5 done + DIVE (the 7th badge). From the Isles' north-west water the storm is seen
-- standing over the WHIRL SHOALS (a SceneCam scene); SURF out into it (plus:whirl_shoals: rain, wind, whitecaps, lightning,
-- WHIRLPOOLS that draw Wes in, spin him and throw him back out), past SAILOR SKIFF's skerry, to CAPTAIN MORROW's ship riding at
-- anchor in the middle - too ringed by whirlpools to come alongside. DIVE in the dark water by its stern into THE GROTTO UNDER
-- THE SHIP (plus:whirl_grotto), up its light shaft into the AIR CAVE (plus:whirl_cave; DECKHAND VANE), up the ladder through the
-- breach in the keel into THE HOLD (plus:morrow_hold; BOSUN GAFF), where LUGIA is chained to the mast's foot. MORROW: Shadow
-- LUGIA Lv 70 + TENTACRUEL / SHARPEDO / MANTINE / LAPRAS; snagged -> done (the storm breaks); knocked out -> morrow2.
local OFFER = { all = { { credits = true }, { flag = "e5.done" }, { flag = "hm.badge_7" } } }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
return {
  kind = "quest",
  id = "lq08",
  title = "Silver in the Storm",
  type = "main",
  chapter = "E5",
  legend = "LQ08",
  -- kyogre12: the KEY (plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys): the STORM GLASS from lq08k times the lulls in the
  -- storm's wall (saltwind_isles' ocean lock round `to_shoals`); a save already in the shoals keeps access (migration)
  legendKey = { item = "storm_glass", row = 0x7E38, quest = "lq08k", keep = { "lq08.seen_shoals", "lq08.done" },
    locks = { { room = "plus:saltwind_isles", ocean = "lq08k_wall" } } },
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:saltwind_isles", x = -440, z = -560, label = "lq08.where" },
  flags = { "asked", "storm_scene", "seen_shoals", "shoals_scene", "seen_grotto", "grotto_scene", "seen_cave", "cave_scene",
    "seen_hold", "hold_scene", "morrow_scene", "beat_morrow", "lugia_ko", "end_scene", "done", "unsealed", "heart_scene", "calm_scene" }, -- kyogre11
  speakers = {
    rui = { name = "rui_name" },
    morrow = { name = "morrow_name", npc = "lq08_morrow" },
  },
  steps = {
    { id = "storm", text = "step_storm", flag = "asked", where = { room = "plus:saltwind_isles", x = -440, z = -560 } },
    { id = "shoals", text = "step_shoals", flag = "seen_shoals", where = { room = "plus:saltwind_isles", x = -470, z = -612 } },
    { id = "dive", text = "step_dive", flag = "seen_grotto", where = { room = "plus:whirl_shoals", x = 110, z = -190 } },
    { id = "cave", text = "step_cave", flag = "seen_hold", where = { room = "plus:whirl_cave", x = 60, z = -170 } },
    { id = "morrow", text = "step_morrow", flag = "done", where = { room = "plus:morrow_hold", x = 36, z = -96 } },
  },
  scripts = {
    -- THE STORM seen from the Isles (north-west of GANNET ISLE)
    storm = function(p)
      if p.flag("asked") then return end
      sound(p, 0x3CA)
      p.setFlag("asked") -- kyogre13: first, so the far storm (saltwind_isles farStorm `when`) is drawn in its own scene
      play(p, "storm_scene", {
        { on = "player", frame = "two", with = "rui", from = 150, say = "storm_far" },
        { on = { x = -600, y = 120, z = -940 }, frame = "ots", secs = 2.0, say = "storm_ship" }, -- kyogre13: over Wes's shoulder at the storm (ocean rooms lift other frames to 45 deg)
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_storm" },
      }, { title = "lq08.title" })
      p.setFlag("asked")
      if p.quest() ~= "active" then p.setQuest("active") end
    end,
    -- into the shoals: the ship in the whirlpools, LUGIA on its deck
    shoals = function(p)
      if p.flag("seen_shoals") then return end
      p.setFlag("seen_shoals")
      play(p, "shoals_scene", {
        { on = { x = 0, y = 20, z = -380 }, frame = "wide", from = 10, dist = 620, elev = 16, say = "shoals_in" },
        { on = { x = 0, y = 34, z = -540 }, frame = "medium", dist = 260, elev = 16, from = 25, secs = 1.8, say = "shoals_ship" }, -- (from the south, over open water: a camera north of the ship stood in the hull)
        { on = "player", frame = "medium", from = 200, elev = 22, secs = 1.2, who = "rui", say = "rui_shoals" }, -- kyogre11: Wes surfing (Rui is not on the water: the two-shot framed open sea)
        { on = { "shoals_deep", "b_boat" }, frame = "medium", elev = 30, from = 170, secs = 1.6, who = "rui", say = "rui_dive" }, -- kyogre11: the dark water and the crew's boat by the stern (subjects, not a bare point)
      }, { title = "lq08.title_shoals" })
    end,
    grotto = function(p)
      if p.flag("seen_grotto") then return end
      p.setFlag("seen_grotto")
      play(p, "grotto_scene", {
        { on = "player", frame = "wide", from = 0, say = "grotto_in" },
        { on = { x = -110, y = 30, z = -230 }, frame = "medium", dist = 200, from = 20, secs = 1.6, say = "grotto_keel" },
      }, { title = "lq08.title_grotto" })
    end,
    cave = function(p)
      if p.flag("seen_cave") then return end
      p.setFlag("seen_cave")
      play(p, "cave_scene", {
        { on = "player", frame = "wide", from = 0, say = "cave_in" },
        { on = { x = 60, y = 30, z = -190 }, frame = "medium", dist = 180, from = 340, secs = 1.4, say = "cave_in" , hold = 0.2 },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_cave" },
      })
    end,
    hold = function(p)
      if p.flag("seen_hold") then return end
      p.setFlag("seen_hold")
      play(p, "hold_scene", {
        { on = "lugia", frame = "medium", dist = 240, elev = 18, from = 0, say = "hold_in" }, -- kyogre11: the captive itself
      }, { title = "lq08.title_hold" })
    end,
    -- CAPTAIN MORROW: Shadow LUGIA; a knocked-out LUGIA is met again
    talk_morrow = function(p)
      p.speaker("morrow")
      if p.flag("done") then return end
      local again = p.flag("lugia_ko")
      if not again then
        play(p, "morrow_scene", {
          { on = "lugia", frame = "medium", dist = 220, elev = 16, from = 20, say = "hold_in" }, -- kyogre11: the captive itself
          { on = "lq08_morrow", frame = "medium", from = 340, secs = 1.2, who = "morrow", say = "morrow_intro" },
        })
      else p.say("morrow_again") end
      -- kyogre9 (played: the snag landed, then the battle was lost - a whiteout): a POKeMON already snagged is not fielded
      -- again; the talk goes straight to the end
      local r = p.flag("shadow.snag_sh32") and "won" or p.trainer(again and "morrow2" or "morrow")
      if r ~= "won" then return end
      p.setFlag("beat_morrow")
      if not p.flag("shadow.snag_sh32") then p.setFlag("lugia_ko"); p.speaker("morrow"); p.say("morrow_ko"); return end
      sound(p, 0x3CA)
      play(p, "end_scene", {
        { on = "lq08_morrow", frame = "medium", from = 10, who = "morrow", say = "morrow_beaten" },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_lugia" },
      })
      p.setFlag("done")
      p.giveItem(19, 2)   -- FULL RESTORE x2
      p.giveItem(110, 3)  -- NUGGET x3
      if p.quest() ~= "done" then p.setQuest("done") end
      p.speaker(nil); p.say("lq08_done")
    end,
    -- kyogre11: LUGIA's SEALED HEART (7.7) at the broken chains: the Light ritual's rule (one RADIANT or three LIGHT standing)
    heart = function(p, arg)
      if p.flag("unsealed") or not p.flag("done") then return end
      if arg and not arg.byA then return end -- (A only: walking past the chains must not start it)
      p.speaker(nil)
      local h = p.oceanHeart and p.oceanHeart(249) or { state = "away" }
      if h.state == "unsealed" then p.setFlag("unsealed"); p.say("heart_open"); return end
      if h.state == "away" then p.say("heart_away"); return end
      p.say("heart_look")
      if (h.have or 0) < (h.need or 1) then p.say("heart_short"); return end
      if not p.yesno("heart_ask") then return end
      local ok = p.oceanUnseal and p.oceanUnseal(249)
      play(p, "heart_scene", {
        { on = "h_mast", frame = "medium", from = 15, elev = 22, say = "heart_ritual" },
        { on = "player", frame = "high", from = 20, elev = 50, dist = 160, secs = 1.6, shake = 1.0, say = ok and "heart_unsealed" or "heart_short" },
      })
      sound(p, 0x3CA)
      if ok then p.setFlag("unsealed") end
    end,
    -- kyogre11: THE STORM BREAKS over the shoals (back up from the grotto with LUGIA won)
    calm = function(p)
      if p.flag("calm_scene") or not p.flag("done") then return end
      sound(p, 0x3CA)
      play(p, "calm_scene", {
        { on = "player", frame = "wide", from = 160, elev = 14, say = "calm_in" },
        { on = { x = 0, y = 40, z = -420 }, frame = "wide", from = 20, elev = 16, dist = 520, secs = 2.2 }, -- MORROW's ship riding at anchor (its drawn hull)
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_calm" },
      }, { title = "lq08.title_shoals" })
      p.setFlag("calm_scene")
    end,
  },
}
