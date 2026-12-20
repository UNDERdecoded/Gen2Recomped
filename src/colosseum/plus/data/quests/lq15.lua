-- COLOSSEUM+ LEGENDS round 15: LQ15 "The Grove Hunt" - CELEBI's legendary quest, chapter E9 (COLOSSEUM_PLUS.md 3.5 E9, 8 LQ15:
-- "the Relic Depths' upper rooms (as E9); Fenn has tracked Celebi to the grove and branded it; snag it; once purified Celebi
-- carries Wes and Rui to the past (E10 is unchanged after that)", 9 #19 the Time Grove). Section 8: every legendary is a SHADOW
-- held by a villain - FENN, the Collector's tracker, brands CELEBI (Lv 68, sh40; normal heart, very large gauge).
-- Gate: E9 done. KEY (plus/legends/LegendKeys): the HOURS KEY (row 0x7E3F) from lq15k "The Ring of Hours" (KEEPER LIORA at
-- the great door); the door itself is lq15k's roomAdd on the SHIFTING HALL (its `when` = the same HAVE condition).
-- THE TIME GROVE (plus:lq15_grove): a forest under the earth, winding between giant trunks and root walls - TRACKER SAPLA
-- (Shadow VILEPLUME) -> THE BROOK in its cleft (TYPE PUZZLE GRASS `vine_bridge`; the loan otherwise) -> THE HOUR STONES:
-- four carved stones in a ring (MOON, SUNSET, NOON, DAWN); the moss-grown carving says the grove remembers the day
-- BACKWARDS ("what came last comes first"): wake them NIGHT, DUSK, NOON, DAWN - a wrong stone puts the whole ring back to
-- sleep (never a soft-lock: start again) -> the ROOT WALL draws apart -> TRACKER HOLM (Shadow BEEDRILL) -> THE GROVE'S
-- HEART (plus:lq15_heart): CELEBI in FENN's BRAND on the root dais (plus/lava LavaField captive + rig), FENN (Shadow CELEBI
-- + SHIFTRY / BRELOOM / NINJASK; the brand pulls at half HP) -> the snag (`lq15.snagged`) -> FENN escapes -> KEEPER LIORA:
-- rewards, LQ15 DONE (`lq15.done`). 3.7: a knocked-out CELEBI is dragged back into the brand once (`brandguard`).
-- E10 (3.6) opens from the purified CELEBI (its own chapter; not part of this quest).
-- CUTSCENES (plus/scene/SceneCam: shots on SUBJECTS; once per save): the grove's first sight, the ring waking, the heart's
-- reveal (CELEBI in the brand, FENN), FENN's escape and the brand breaking.
local ORDER = { "night", "dusk", "noon", "dawn" }
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
-- an HOUR STONE: wake it if it is the next in the grove's order, else every stone falls asleep again
local function hour(name)
  return function(p)
    p.speaker(nil)
    if p.flag("hours") or p.flag("h_" .. name) then p.say("stone_lit"); return end
    p.say("stone_look_" .. name)
    if not p.yesno("stone_ask") then return end
    local n = 0
    for _, h in ipairs(ORDER) do if p.flag("h_" .. h) then n = n + 1 end end
    if ORDER[n + 1] ~= name then
      for _, h in ipairs(ORDER) do if p.flag("h_" .. h) then p.setFlag("h_" .. h, false) end end
      sound(p, 0x44)
      p.say("stone_wrong")
      return
    end
    p.setFlag("h_" .. name)
    sound(p, 0x3CA)
    p.say("stone_wakes")
    if n + 1 == #ORDER then
      p.setFlag("hours")
      -- SCENE 2 - THE RING WAKES: the four stones lit, then the root wall drawing apart
      scene(p, nil, {
        { on = { "hour_night", "hour_dusk", "hour_noon", "hour_dawn" }, frame = "high", from = 0, elev = 44, say = "hours_done" },
        { on = "lq15_roots", frame = "medium", from = 0, elev = 20, secs = 1.8, shake = 0.8 },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_hours", who = "rui" },
      })
    end
  end
end
return {
  kind = "quest",
  id = "lq15",
  title = "The Grove Hunt",
  type = "main",
  chapter = "E9",
  legend = "LQ15",
  offer = { flag = "e9.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e9_shift", x = 0, z = -240, label = "lq15.where" },
  legendKey = {
    item = "hours_key", row = 0x7E3F, quest = "lq15k",
    keep = { "lq15.asked", "lq15.beat_fenn", "lq15.done" },
    locks = {}, -- (the door is lq15k's roomAdd on the SHIFTING HALL: its `when` carries the same HAVE condition)
  },
  giver = "liora",
  flags = { "asked", "h_night", "h_dusk", "h_noon", "h_dawn", "hours", "brook", "seen_heart", "beat_fenn", "fenn_gone", "celebi_ko",
    "resnag_done", "gone", "snagged", "rewarded", "done" },
  speakers = {
    rui = { name = "rui_name" },
    fenn = { name = "fenn_name", npc = "lq15_fenn" },
    liora = { name = "liora_name", npc = "lq15_liora" },
  },
  steps = {
    { id = "in", text = "step_in", flag = "asked", where = { room = "plus:e9_shift", x = 0, z = -240 } },
    { id = "brook", text = "step_brook", flag = "brook", where = { room = "plus:lq15_grove", x = -40, z = 40 } },
    { id = "hours", text = "step_hours", flag = "hours", where = { room = "plus:lq15_grove", x = 0, z = -120 } },
    { id = "fenn", text = "step_fenn", flag = "seen_heart", where = { room = "plus:lq15_heart", x = 0, z = -100 } },
    { id = "snag", text = "step_snag", flag = "beat_fenn", where = { room = "plus:lq15_heart", x = 0, z = -100 } },
    { id = "liora", text = "step_liora", flag = "done", where = { room = "plus:lq15_heart", x = 40, z = 60 }, npc = "lq15_liora" },
  },
  typePuzzles = {
    { id = "brook", wired = true, obstacle = "lq15_brook", type = "GRASS", room = "plus:lq15_grove", at = "the brook's cleft across the grove's path",
      what = "a GRASS-type POKeMON coaxes the old vines into a bridge over the brook",
      alt = "no GRASS type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
  },
  scripts = {
    -- SCENE 1 - THE TIME GROVE: the forest under the earth, the ring of stones, the trackers between the trunks
    grove_in = function(p)
      if p.flag("asked") then return end
      p.setFlag("asked"); p.setQuest("active")
      scene(p, "lq15.seen_grove", {
        { on = "player", frame = "high", from = 0, elev = 36, dist = 240, say = "grove_first" },
        { on = { "hour_night", "hour_dawn" }, frame = "wide", from = 0, elev = 24, secs = 2.4, say = "grove_hours" },
        { on = "lq15_sapla", frame = "medium", from = 10, elev = 14, secs = 1.6, alert = "lq15_sapla", say = "grove_trackers" },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_grove", who = "rui" },
      }, { title = "lq15.scene_title" })
    end,
    carving = function(p) p.speaker(nil); p.say("carving") end,
    stone_night = hour("night"), stone_dusk = hour("dusk"), stone_noon = hour("noon"), stone_dawn = hour("dawn"),
    roots = function(p) if not p.flag("hours") then p.speaker(nil); p.say("roots_look") end end,
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    -- SCENE 3 - THE GROVE'S HEART: the hollow, CELEBI in the brand on the dais, FENN
    heart_in = function(p)
      if p.flag("shadow.snag_sh40") and not p.flag("snagged") then p.setFlag("snagged") end
      if p.flag("seen_heart") then return end
      scene(p, "lq15.seen_heart", {
        { on = "player", frame = "high", from = 0, elev = 38, dist = 230, say = "heart_first" },
        { on = "captives:1", frame = "close", from = 0, elev = 16, secs = 1.8, shake = 0.6, say = "heart_celebi" },
        { on = "lq15_fenn", frame = "medium", from = 0, elev = 10, secs = 1.4, alert = "lq15_fenn", say = "fenn_reveal", who = "fenn" },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_heart", who = "rui" },
      })
      p.setFlag("seen_heart")
    end,
    talk_fenn = function(p)
      p.speaker("fenn")
      if p.flag("beat_fenn") then p.say("fenn_after"); return end
      p.say("fenn_intro")
      p.say("fenn_cage")
      local snaggedBefore = p.flag("shadow.snag_sh40")
      local r = p.trainer(snaggedBefore and "fenn2" or "fenn")
      if p.flag("shadow.snag_sh40") and not p.flag("snagged") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_fenn")
      p.speaker("fenn")
      if p.flag("shadow.snag_sh40") then p.setFlag("snagged"); p.say("fenn_snagged")
      else p.setFlag("celebi_ko"); p.say("fenn_ko") end
      -- SCENE 4 - THE ESCAPE: FENN backs into the roots and is gone; the brand's lines run gold and scatter
      scene(p, nil, { { on = "lq15_fenn", frame = "medium", from = 15, elev = 12, say = "fenn_escape", who = "fenn" } })
      p.walk("lq15_fenn", 120, -60)
      sound(p, 0x44)
      p.setFlag("fenn_gone")
      scene(p, nil, {
        { on = "lq15_dais", frame = "medium", from = 0, elev = 26, secs = 1.4, shake = 0.8, say = "brand_breaks" },
        { on = "lq15_liora", frame = "medium", from = 0, elev = 14, secs = 1.4, say = "liora_arrives", who = "liora" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_fenn", who = "rui" },
      })
    end,
    -- the BRAND on the dais: a knocked-out CELEBI dragged back (3.7: fielded ONCE more), else the brand's look
    brand = function(p)
      p.speaker(nil)
      if p.flag("celebi_ko") and not p.flag("resnag_done") then
        p.say("brand_rebinds")
        if not p.yesno("brand_fight") then return end
        local r = p.trainer("brandguard")
        if r ~= "won" then return end
        p.setFlag("resnag_done")
        if p.flag("shadow.snag_sh40") then p.setFlag("snagged"); p.say("brand_snagged")
        else p.setFlag("gone"); p.say("brand_lost") end
        return
      end
      if p.flag("snagged") then p.say("brand_empty"); return end
      if p.flag("beat_fenn") then p.say("brand_broken"); return end
      p.say("brand_look")
    end,
    -- THE END: KEEPER LIORA in the heart - rewards, LQ15 DONE
    talk_liora = function(p)
      if p.flag("shadow.snag_sh40") and not p.flag("snagged") then p.setFlag("snagged") end
      p.speaker("liora")
      if p.flag("done") then p.say("liora_after"); return end
      if p.flag("celebi_ko") and not p.flag("resnag_done") then p.say("liora_net_hint"); return end
      p.say(p.flag("snagged") and "liora_end_snagged" or "liora_end_gone")
      if not p.flag("rewarded") then
        p.say("liora_reward")
        p.giveItem(98, 1)   -- LEAF STONE
        p.giveItem(205, 1)  -- MIRACLE SEED
        p.giveItem(33, 2)   -- REVIVAL HERB x2
        p.setFlag("rewarded")
      end
      p.setFlag("done")
      p.setQuest("done")
      p.speaker(nil)
      p.say("lq15_done")
      if p.lightAward then pcall(p.lightAward, 600, "lq15 grove") end
    end,
  },
}
