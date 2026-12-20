-- COLOSSEUM+ KYOGRE round 6: chapter E5 SALTWIND - its MAIN quest "The Net Raiders" (COLOSSEUM_PLUS.md 3.5 E5, 9 #14 / #15,
-- 8: LQ05's gate). Gate: the credits + E4 done. HARBOURMASTER WADE at SALTWIND COVE: night after night the Cove's nets are
-- cut and hauled off by divers in black suits. Wes catches RAIDER SKATE at the jetty (+ Shadow SEALEO); he runs north-east
-- by dinghy to the SALTWIND ISLES. On the Isles: the raiders' path across the reef is lost in the dark - KEEPER BRAM's old
-- lighthouse is out (SQ53); its lamp room's MIRRORS turned right (PUZZLE 1) throw the beam onto the reef and show the
-- path; RAIDER GULLY (+ Shadow GOREBYSS) on it; the raiders' CAMP and BOSUN KELLAN (+ Shadow WAILORD) at the SALVAGE
-- WINCH. The winch's DIVING BELL (PUZZLE 2: its depth from the camp's three notes) comes up with the raiders' log: the
-- nets hauled the parts of a PRESSURE DOME down past the end of the Gull Trench, for CAPTAIN ONDRA - and something huge
-- under it. E5 ends; LQ05 "The Tide Cave" opens (its offer reads e5.done: no fixture).
-- Puzzles distinct from LQ05's (sluices / tide / echoes / ballast / sonar / lenses): a LIGHT BEAM over mirrors, and a
-- CLUE SUM (three notes -> one depth). Never a soft-lock: a mirror turns back round, a wrong depth only scrapes the bell.
local OFFER = { all = { { credits = true }, { flag = "e4.done" } } }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
-- PUZZLE 1: the mirrors' right quarter-turns (0..3) and where the beam ends when one is wrong
local RIGHT = { 1, 3, 2 }
local DIRS = { "the stair", "the north wall", "the keeper's shelves", "the floor" }
local function beam(p)
  for k = 1, 3 do
    local v = p.var("m" .. k) or 0
    if v ~= RIGHT[k] then return k, v end
  end
  return nil
end
local function mirror(p, k)
  p.speaker(nil)
  if p.flag("lit") then p.say("mirror_lit"); return end
  local v = p.var("m" .. k) or 0
  p.say("mirror_" .. k .. "_look")
  if not p.yesno("mirror_turn") then return end
  v = (v + 1) % 4
  p.setVar("m" .. k, v)
  sound(p, 0x47)
  local bad, bv = beam(p)
  if bad then
    p.say("beam_stops", { n = tostring(bad), at = DIRS[(bv % 4) + 1] })
    return
  end
  p.setFlag("lit")
  sound(p, 0x3CA)
  play(p, "lit_scene", {
    { on = "l_lamp", frame = "medium", from = 0, say = "lit_lamp" },
    { on = "light_window", frame = "medium", from = 300, secs = 1.4, say = "lit_window" },
    { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_lit" },
  })
end
-- PUZZLE 2: the bell's depth (the notes: TEN under the pier mark; the pier mark = the buoy chain's fathoms; the chain: 8)
local DEPTHS = { "12", "15", "18", "21", "24" }
local RIGHT_DEPTH = 3
return {
  kind = "quest",
  id = "e5",
  title = "The Net Raiders",
  type = "main",
  chapter = "E5",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:saltwind_cove", x = 150, z = -40, label = "e5.where" },
  giver = "wade",
  flags = { "asked", "raid_scene", "beat_skate", "skate_gone", "raid", "isles", "isles_scene", "lit", "lit_scene", "camp", "camp_scene",
    "kellan_scene", "beat_kellan", "kellan_gone", "bell", "bell_scene", "done" },
  speakers = {
    rui = { name = "rui_name" },
    wade = { name = "wade_name", npc = "e5_wade" },
    skate = { name = "skate_name", npc = "e5_skate" },
    kellan = { name = "kellan_name", npc = "e5_kellan" },
  },
  mails = {
    { id = "nets", from = "wade_name", subject = "mail_subject", body = "mail_body", when = OFFER },
  },
  steps = {
    { id = "wade", text = "step_wade", flag = "asked", where = { room = "plus:saltwind_cove", x = 150, z = -40 } },
    { id = "raid", text = "step_raid", flag = "raid", where = { room = "plus:saltwind_cove", x = 100, z = -60 } },
    { id = "isles", text = "step_isles", flag = "isles", where = { room = "plus:sea_s1", x = 2000, z = 1900 } },
    { id = "lit", text = "step_lit", flag = "lit", where = { room = "plus:saltwind_light", x = 0, z = -116 } },
    { id = "camp", text = "step_camp", flag = "beat_kellan", where = { room = "plus:saltwind_isles", x = 200, z = -200 } },
    { id = "bell", text = "step_bell", flag = "done", where = { room = "plus:saltwind_isles", x = 200, z = -236 } },
  },
  scripts = {
    talk_wade = function(p)
      p.speaker("wade")
      if p.flag("done") then p.say("wade_after"); return end
      if not p.flag("asked") then
        play(p, nil, {
          { on = "e5_wade", frame = "two", with = "player", from = 20, who = "wade", say = "wade_intro" },
          { on = "e5_skate", frame = "medium", from = 340, secs = 1.6, who = "wade", say = "wade_jetty" },
        })
        p.setFlag("asked")
        if p.quest() ~= "active" then p.setQuest("active") end
        return
      end
      if not p.flag("raid") then p.say("wade_wait"); return end
      if not p.flag("isles") then p.say("wade_chart"); return end
      p.say("wade_isles")
    end,
    -- the raid at the jetty: RAIDER SKATE at the Cove's nets
    raid = function(p)
      if p.flag("raid") or not p.flag("asked") then return end
      play(p, "raid_scene", {
        { on = "e5_skate", frame = "medium", from = 20, say = "raid_seen" },
        { on = { "e5_skate", "player" }, frame = "two", from = 340, secs = 1.2, who = "skate", say = "skate_intro" },
      })
      if not p.flag("beat_skate") then
        local r = p.trainer("skate")
        if r ~= "won" then return end
        p.setFlag("beat_skate")
      end
      play(p, nil, {
        { on = "e5_skate", frame = "medium", from = 10, who = "skate", say = "skate_beaten" },
      })
      p.lock()
      if p.walk then pcall(p.walk, "e5_skate", 160, -110) end
      p.wait(0.6); sound(p, 0x47)
      p.setFlag("skate_gone"); p.setFlag("raid")
      p.unlock()
      p.speaker(nil); p.say("skate_fled")
      p.speaker("rui"); p.say("rui_raid"); p.speaker(nil)
    end,
    arrive_isles = function(p)
      p.setFlag("isles")
      play(p, "isles_scene", {
        { on = { x = 0, y = 3, z = 160 }, frame = "wide", from = 0, say = "isles_arrive" },
        { on = "isles_light", frame = "wide", from = 20, secs = 1.8, say = "isles_light" },
        { on = { x = 210, y = 3, z = 100 }, frame = "medium", from = 340, secs = 1.6, say = "isles_reef" },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_isles" },
      }, { title = "e5.title_isles" })
    end,
    mirror1 = function(p) return mirror(p, 1) end,
    mirror2 = function(p) return mirror(p, 2) end,
    mirror3 = function(p) return mirror(p, 3) end,
    arrive_camp = function(p)
      p.setFlag("camp")
      play(p, "camp_scene", {
        { on = { x = 210, y = 6, z = -100 }, frame = "wide", from = 0, say = "camp_arrive" },
        { on = "c_winch", frame = "medium", from = 330, secs = 1.6, say = "camp_winch" },
      })
    end,
    talk_kellan = function(p)
      if p.flag("beat_kellan") then p.speaker("kellan"); p.say("kellan_after"); return end
      play(p, "kellan_scene", {
        { on = "e5_kellan", frame = "close", from = 10, who = "kellan", say = "kellan_intro" },
        { on = { "e5_kellan", "player" }, frame = "two", from = 340, secs = 1.2, who = "kellan", say = "kellan_dare" },
      })
      local r = p.trainer("kellan")
      if r ~= "won" then return end
      p.setFlag("beat_kellan")
      p.speaker("kellan"); p.say("kellan_beaten")
      p.lock()
      if p.walk then pcall(p.walk, "e5_kellan", 260, -260) end
      p.wait(0.6); sound(p, 0x47)
      p.setFlag("kellan_gone")
      p.unlock()
      p.speaker(nil); p.say("kellan_gone_line")
    end,
    -- PUZZLE 2: the salvage winch
    winch = function(p)
      p.speaker(nil)
      if p.flag("bell") then p.say("winch_done"); return end
      if not p.flag("beat_kellan") then p.say("winch_guarded"); return end
      p.say("winch_look")
      local pick = p.choose and p.choose("winch_ask", DEPTHS) or RIGHT_DEPTH
      if pick ~= RIGHT_DEPTH then
        sound(p, 0x47)
        p.say(((tonumber(DEPTHS[pick] or "0") or 0) < 18) and "bell_short" or "bell_deep")
        return
      end
      sound(p, 0x3CA)
      p.setFlag("bell")
      play(p, "bell_scene", {
        { on = "c_bell", frame = "medium", from = 20, shake = 0.4, say = "bell_up" },
        { on = "c_bell", frame = "close", from = 340, secs = 1.2, say = "bell_log" },
        { on = { x = -600, y = 0, z = 200 }, frame = "wide", from = 80, secs = 2.0, say = "bell_deep_lead" },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_bell" },
      }, { title = "e5.title_end" })
      p.setFlag("done")
      p.speaker(nil); p.say("reward")
      p.giveItem(2, 5)    -- ULTRA BALL x5
      p.giveItem(19, 2)   -- FULL RESTORE x2
      p.giveItem(110, 1)  -- NUGGET
      if p.quest() ~= "done" then p.setQuest("done") end
      p.say("e5_done")
    end,
  },
}
