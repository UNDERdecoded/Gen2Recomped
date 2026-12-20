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
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:saltwind_isles", x = -440, z = -560, label = "lq08.where" },
  flags = { "asked", "storm_scene", "seen_shoals", "shoals_scene", "seen_grotto", "grotto_scene", "seen_cave", "cave_scene",
    "seen_hold", "hold_scene", "morrow_scene", "beat_morrow", "lugia_ko", "end_scene", "done" },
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
      play(p, "storm_scene", {
        { on = "player", frame = "two", with = "rui", from = 150, say = "storm_far" },
        { on = "player", frame = "wide", from = 150, elev = 12, secs = 2.0, say = "storm_ship" },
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
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_shoals" },
        { on = { x = 110, y = 2, z = -190 }, frame = "medium", dist = 220, elev = 30, from = 170, secs = 1.6, who = "rui", say = "rui_dive" },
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
        { on = { x = 0, y = 30, z = -170 }, frame = "medium", dist = 240, elev = 18, from = 0, say = "hold_in" },
      }, { title = "lq08.title_hold" })
    end,
    -- CAPTAIN MORROW: Shadow LUGIA; a knocked-out LUGIA is met again
    talk_morrow = function(p)
      p.speaker("morrow")
      if p.flag("done") then return end
      local again = p.flag("lugia_ko")
      if not again then
        play(p, "morrow_scene", {
          { on = { x = 0, y = 30, z = -170 }, frame = "medium", dist = 220, elev = 16, from = 20, say = "hold_in" },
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
  },
}
