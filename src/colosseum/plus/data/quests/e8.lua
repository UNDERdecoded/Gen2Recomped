-- COLOSSEUM+ LEGENDS round 14: chapter E8 "Star Watch" - its MAIN quest (COLOSSEUM_PLUS.md 3.5 E8, 8 LQ13, 9 #9 / #18), and
-- LQ13's KEY QUEST (section 8 keys, plus/legends/LegendKeys: it hands over the STAR CHART, + key item row 0x7E3D = 0x7E30 +
-- 13; `e8.key`). Gate: the credits + E6 part 1 (the plan's E8 row). E6 HIGHMESA "The Elders' Trials" is RAYQUAZA r2's
-- chapter: its part 1 = the first trial passed (THE GALE, `e6.beat_haldis`), or `e6.part1` / `e6.done` / LQ09 done - all
-- read only.
-- The story: the MESA OBSERVATORY on WATCHTOWER MESA (the I6 relay station's neighbour) waits for a meteor shower that comes
-- once in a thousand years - the old astronomers called its peak the WISHING NIGHT. ASTRONOMER IDA QUELL needs her STAR
-- CHART finished for it: VESK's SIGNALS TEAM (the Cipher remnant's signals men; VESK of I7 / I8, now their chief) have
-- taken the dome, chased her assistant OREN off, and stolen the chart's last pages to track what fell in STARFALL BASIN.
-- IDA waits by the relay station's service road on R3 (JUNO's road, I6): the service gate opens for her, the yard's old
-- SWITCHBACK climbs to the observatory grounds (plus:e8_grounds) -> SIGNALS HAND KADE (Shadow STARMIE) -> the STAR TRAIL
-- down the mesa's back (plus:e8_trail: the ROCKSLIDE - TYPE PUZZLE ROCK; SIGNALS HAND DOV, Shadow MR. MIME) -> STARFALL
-- BASIN (plus:e8_basin: SURVEYOR GAUL; the three SIGHTING STONES - the puzzle: each ring sight turned to the bearing IDA's
-- chart page gives; their light cuts the dust that hides the way north; the FISSURE - TYPE PUZZLE PSYCHIC) -> THE SCAR
-- (plus:e8_scar: LIEUTENANT SOLENNE, Shadow CLEFAIRY, a 3.7 re-issue holder; the stolen CHART PAGES and the team's log:
-- what fell here did not stay down) -> IDA: the STAR CHART (LQ13's key), rewards, E8 DONE -> LQ13 (quests/lq13.lua).
-- Side quests: SQ66 The Lost Lenses (OREN), SQ67 Skyfall Hunter (METEOR HUNTER DUSTIN).
-- CUTSCENES (plus/scene/SceneCam, shots on SUBJECTS; once per save): the grounds' first sight, the basin's first sight, the
-- stones' light, the scar's first sight, SOLENNE's retreat, IDA finishing the chart.
local OFFER = { all = { { credits = true }, { any = { { flag = "e6.beat_haldis" }, { flag = "e6.part1" }, { flag = "e6.done" }, { flag = "lq09.done" } } } } }
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
-- the SIGHTING STONES: each ring sight is turned to one of eight bearings; the chart page's answer: WEST stone -> the KILN
-- in the NORTH-EAST, EAST stone -> the LANTERN in the NORTH-WEST, NORTH stone -> the CROWN due NORTH
local BEARINGS = { "NORTH", "NORTH-EAST", "EAST", "SOUTH-EAST", "SOUTH", "SOUTH-WEST", "WEST", "NORTH-WEST" }
local ANSWER = { w = 2, e = 8, n = 1 }
local function stonesOk(p) return p.var("sw") == ANSWER.w and p.var("se") == ANSWER.e and p.var("sn") == ANSWER.n end
local function stone(which)
  return function(p)
    p.speaker(nil)
    if p.flag("stones") then p.say("stone_lit"); return end
    local cur = p.var("s" .. which)
    p.say("stone_look_" .. which, { dir = BEARINGS[tonumber(cur) or 0] or "nowhere in particular" })
    local labels = {}
    for i, b in ipairs(BEARINGS) do labels[i] = b end
    labels[#labels + 1] = "LEAVE IT"
    local i = p.choose("stone_ask", labels)
    if not BEARINGS[i] then return end
    p.setVar("s" .. which, i)
    if p.sound then pcall(p.sound, 0x44) end
    p.say("stone_set", { dir = BEARINGS[i] })
    if stonesOk(p) then
      p.setFlag("stones")
      scene(p, nil, {
        { on = "stone_" .. which, frame = "high", from = 0, elev = 48, say = "stones_glow" },
        { on = { "stone_w", "stone_e", "stone_n" }, frame = "high", from = 0, elev = 40, secs = 2.4, say = "stones_line" },
        { on = "to_scar", frame = "wide", from = 0, elev = 24, secs = 2.0, say = "stones_dust" },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_stones", who = "rui" },
      })
    end
  end
end
return {
  kind = "quest",
  id = "e8",
  title = "Star Watch",
  type = "main",
  chapter = "E8",
  legendKeyOf = "lq13",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r3", x = 262, z = 11210, label = "e8.where" },
  giver = "ida",
  flags = { "asked", "seen_grounds", "beat_kade", "rubble", "seen_trail", "seen_basin", "stones", "fissure", "seen_scar", "beat_solenne",
    "solenne_gone", "pages", "key", "rewarded", "done", "chest" },
  speakers = {
    ida = { name = "ida_name", npc = "e8_ida" },
    solenne = { name = "solenne_name", npc = "e8_solenne" },
    rui = { name = "rui_name" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:road_r3", x = 262, z = 11210 } },
    { id = "grounds", text = "step_grounds", flag = "beat_kade", where = { room = "plus:e8_grounds", x = 30, z = 30 } },
    { id = "trail", text = "step_trail", flag = "rubble", where = { room = "plus:e8_trail", x = 10, z = -30 } },
    { id = "stones", text = "step_stones", flag = "stones", where = { room = "plus:e8_basin", x = 0, z = -40 } },
    { id = "scar", text = "step_scar", flag = "beat_solenne", where = { room = "plus:e8_scar", x = 40, z = -40 } },
    { id = "pages", text = "step_pages", flag = "pages", where = { room = "plus:e8_scar", x = 76, z = -40 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:e8_grounds", x = -96, z = -24 } },
  },
  typePuzzles = {
    { id = "rubble", wired = true, obstacle = "e8_rubble", type = "ROCK", room = "plus:e8_trail", at = "the rockslide across the STAR TRAIL",
      what = "a ROCK-type POKeMON shoulders the slide's boulders aside: the trail down to the basin is open",
      alt = "no ROCK type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
    { id = "fissure", wired = true, obstacle = "e8_fissure", type = "PSYCHIC", room = "plus:e8_basin", at = "the fissure across the basin's north neck",
      what = "a PSYCHIC-type POKeMON lifts a fallen slab across the fissure: the way to THE SCAR",
      alt = "no PSYCHIC type: the loan POKeMON" },
  },
  -- IDA by the relay station's service road on R3 (road units, joined to ROAD's room at load: legends/LegendKeys roadAdd),
  -- a little past JUNO (I6); the service gate opens for E8 too (quests/i6.lua roadMark `open`)
  roadAdds = {
    room = "plus:road_r3",
    npcs = {
      { id = "e8_ida_road", char = 31, x = 262, y = 18, z = 11210, f = 90, talk = "e8.talk_ida_road", name = "e8.ida_name",
        when = { all = { OFFER, { flag = "e8.asked", is = false } } } },
    },
  },
  scripts = {
    talk_ida_road = function(p)
      p.speaker("ida")
      if p.flag("asked") then p.say("ida_road_after"); return end
      p.say("ida_ask")
      if not p.yesno("ida_will") then p.say("ida_later"); return end
      p.setFlag("asked"); p.setQuest("active")
      p.say("ida_go")
    end,
    switch_shut = function(p) if not p.flag("asked") then p.speaker(nil); p.say("switch_shut") end end,
    -- SCENE 1 - THE OBSERVATORY: the dome on the mesa's top, the signals team's hand on the path, IDA's camp
    grounds_in = function(p)
      if p.flag("seen_grounds") then return end
      scene(p, "e8.seen_grounds", {
        { on = "obs_dome", frame = "wide", from = 0, elev = 18, say = "grounds_first" },
        { on = "e8_kade", frame = "medium", from = 20, elev = 14, secs = 1.6, say = "grounds_kade", alert = "e8_kade" },
        { on = "camp_tent1", frame = "medium", from = 340, elev = 20, secs = 1.6, say = "grounds_camp" },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_grounds", who = "rui" },
      }, { title = "e8.scene_title" })
      p.setFlag("seen_grounds")
    end,
    talk_ida = function(p)
      p.speaker("ida")
      if p.flag("done") then p.say("ida_done_after"); return end
      if p.flag("pages") then
        -- SCENE 6 - THE STAR CHART: IDA at her table with the pages; the dome behind her
        scene(p, nil, {
          { on = { "e8_ida", "camp_table" }, frame = "two", from = 10, elev = 18, say = "ida_pages", who = "ida" },
          { on = "obs_dome", frame = "wide", from = 0, elev = 22, secs = 2.0, say = "ida_chart", who = "ida" },
        })
        p.setFlag("key")
        p.speaker(nil); p.say("got_chart")
        if not p.flag("rewarded") then
          p.giveItem(109, 2)  -- STAR PIECE x2
          p.giveItem(94, 1)   -- MOON STONE
          p.giveItem(68, 2)   -- RARE CANDY x2
          p.setFlag("rewarded")
        end
        p.speaker("ida"); p.say("ida_watch")
        p.setFlag("done"); p.setQuest("done")
        p.speaker(nil); p.say("e8_done")
        return
      end
      if p.flag("beat_solenne") then p.say("ida_case"); return end
      if p.flag("stones") then p.say("ida_scar"); return end
      if p.flag("rubble") then p.say("ida_basin"); return end
      if p.flag("beat_kade") then p.say("ida_trail"); return end
      p.say("ida_grounds")
    end,
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    dome_shut = function(p)
      p.speaker(nil)
      if p.flag("done") then p.say("dome_shut_watch"); return end
      p.say("dome_shut")
    end,
    -- the CARETAKER'S CHEST by the dome: SQ37's OBSERVATORY KEY opens it (optional; I6's side quest)
    chest = function(p)
      p.speaker(nil)
      if p.flag("chest") then p.say("chest_empty"); return end
      if not p.flag("sq37.key") then p.say("chest_locked"); return end
      p.say("chest_open")
      p.giveItem(108, 3)  -- STARDUST x3
      p.giveItem(71, 1)   -- PP MAX
      p.setFlag("chest")
      p.say("chest_note")
    end,
    trail_in = function(p)
      if p.flag("seen_trail") then return end
      p.setFlag("seen_trail")
      p.speaker(nil); p.say("trail_first")
      p.speaker("rui"); p.say("rui_trail"); p.speaker(nil)
    end,
    -- SCENE 2 - STARFALL BASIN: the bowl under its rim, the three stones on their knolls, the dust over the north neck
    basin_in = function(p)
      if p.flag("seen_basin") then return end
      scene(p, "e8.seen_basin", {
        { on = "player", frame = "high", from = 0, elev = 34, dist = 260, say = "basin_first" },
        { on = { "stone_w", "stone_e", "stone_n" }, frame = "wide", from = 0, elev = 26, secs = 2.4, say = "basin_stones" },
        { on = "e8_fissure", frame = "medium", from = 0, elev = 22, secs = 1.8, say = "basin_dust" },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_basin", who = "rui" },
      })
      p.setFlag("seen_basin")
    end,
    stone_w = stone("w"), stone_e = stone("e"), stone_n = stone("n"),
    fissure_wait = function(p) if not p.flag("stones") then p.speaker(nil); p.say("dust_wall") end end,
    -- SCENE 4 - THE SCAR: the glassed bowl, the empty pit, SOLENNE at the survey rig
    scar_in = function(p)
      if p.flag("seen_scar") then return end
      scene(p, "e8.seen_scar", {
        { on = "pit_shard3", frame = "high", from = 0, elev = 40, dist = 220, say = "scar_first" },
        { on = "pit_shard1", frame = "close", from = 20, elev = 30, secs = 1.6, say = "scar_pit" },
        { on = "e8_solenne", frame = "medium", from = 0, elev = 12, secs = 1.4, say = "solenne_reveal", who = "solenne", alert = "e8_solenne" },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_scar", who = "rui" },
      })
      p.setFlag("seen_scar")
    end,
    talk_solenne = function(p)
      p.speaker("solenne")
      if p.flag("beat_solenne") then p.say("solenne_after"); return end
      p.say("solenne_intro")
      local r = p.trainer("solenne")
      if r ~= "won" then return end
      p.setFlag("beat_solenne")
      -- SCENE 5 - THE RETREAT: SOLENNE backs off over the rim; the rig's case left behind
      scene(p, nil, {
        { on = "e8_solenne", frame = "medium", from = 0, elev = 14, say = "solenne_beaten", who = "solenne" },
      })
      p.walk("e8_solenne", 150, -40)
      p.setFlag("solenne_gone")
      scene(p, nil, {
        { on = "rig_case", frame = "close", from = 0, elev = 24, secs = 1.0, say = "solenne_gone" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_solenne", who = "rui" },
      })
    end,
    case = function(p)
      p.speaker(nil)
      if p.flag("pages") then p.say("case_empty"); return end
      if not p.flag("beat_solenne") then p.say("case_guarded"); return end
      p.say("case_open")
      p.setFlag("pages")
      p.say("case_log")
      p.speaker("rui"); p.say("rui_log"); p.speaker(nil)
    end,
    pit = function(p)
      p.speaker(nil)
      p.say(p.flag("pages") and "pit_after" or "pit_look")
    end,
  },
}
