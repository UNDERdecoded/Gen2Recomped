-- COLOSSEUM+ LEGENDS round 1: LQ02 "The Storm Mast" (ZAPDOS; COLOSSEUM_PLUS.md 8 / 9 #9, chapter I6 Signal at the Mesa) -
-- FOUNDATION. Gate: the Under's lab chain (disc flag 1101, read only) + three circuit badges. Giver: LINEWORKER MARTA (a
-- disc character by reference). Villain: STORM LEAD LIESEL of the WEATHER UNIT (new). The mesa room (plus:lq02_mesa) is
-- walkable; its road link (R13 Watchtower) is ROAD's (note sent; nothing in plus/road/* edited) - until then the quest
-- shows NOT YET in the journal on saves without the gate, and its rooms are reached by the editor / warp only.
-- Round 2: the junctions as a power-ROUTING puzzle (rooms/lq02_mesa.lua), type puzzles wired, the storm look, ZAPDOS shown,
-- the 3.7 re-snag (a WEATHER UNIT engineer, Lv 51); the way in is ROAD r5's R3 door (to_lq02_mesa).
local FIRST = { any = { { flag = "lq18.done" }, { flag = "lq02.asked" }, { flag = "lq02k.asked" }, { credits = true } } } -- cpcred1 (Mew / Mewtwo first: see lq01.lua)
local GATE = { all = { { discFlag = 1101 }, { badges = 3 }, FIRST } } -- cpcred1: + FIRST
-- legends12 (user 2026-12-18: cutscenes at the beats that deserve them): a short field scene in the game's style - the
-- scene lock, letterbox bars, the scene camera (plus/space/SpaceScene: p.sceneCam / p.sceneEnd) along `shots`, the "!"
-- over a person, lines; once per `flag` (none can be replayed, so no skip; SpaceScene lets the camera go by itself if
-- the script ends early). shots = { { eye = {x,y,z}, at = {x,y,z}, secs = glide, hold = seconds, alert = id, say = key, who = speaker } }
local function scene(p, flag, shots)
  if not (p.sceneCam and p.lock) then return false end -- (an api without the scene tools: the beat's lines only)
  if p.flag(flag) then return false end
  p.setFlag(flag)
  p.lock(); p.wait(0.2); p.sceneBars(true) -- (a beat fired on arrival: let the new room's first frames run, the scene camera binds to that room)
  for i, s in ipairs(shots) do
    p.sceneCam({ eye = s.eye, at = s.at, secs = (i == 1) and 0 or (s.secs or 1.6) })
    p.wait(((i == 1) and 0 or (s.secs or 1.6)) + (s.hold or 0.5))
    if s.alert then p.alert(s.alert); p.wait(0.7) end
    if s.say then p.speaker(s.who); p.say(s.say) end
  end
  p.sceneEnd(0.8); p.wait(0.9); p.sceneBars(false); p.unlock()
  return true
end


return {
  kind = "quest",
  id = "lq02",
  title = "The Storm Mast",
  type = "main",
  legend = "LQ02",
  offer = GATE,
  offerHint = "offer_hint",
  where = { room = "plus:lq02_mesa", label = "lq02.where" },
  giver = "marta",
  -- legends r5 (user 2026-12-17: the legendary areas locked behind KEYS from NEW MAIN QUESTS): the R3 trail gate opens only
  -- with the MAST KEY from the key quest lq02k (plus/legends/LegendKeys ANDs it into roadMark.open); keep = migration
  legendKey = { item = "mast_key", row = 0x7E32, quest = "lq02k", keep = { "lq02.asked", "lq02.climbed", "lq02.done" } },
  flags = { "scene_reveal", "asked", "climbed", "j1", "j2_earthed", "j2", "j3", "junctions", "lift_power", "beat_liesel", "snagged", "zapdos_ko", "revisit", "resnag_done", "gone", "done" },
  speakers = { marta = { name = "marta_name", npc = "lq02_marta" }, liesel = { name = "liesel_name", npc = "lq02_liesel" }, eng = { name = "eng_name", npc = "lq02_eng" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:lq02_mesa" } },
    { id = "climb", text = "step_climb", flag = "climbed", where = { room = "plus:lq02_mesa" } },
    { id = "junctions", text = "step_junctions", flag = "j3", where = { room = "plus:lq02_mesa" } },
    { id = "liesel", text = "step_liesel", flag = "beat_liesel", where = { room = "plus:lq02_mesa" } },
    { id = "snag", text = "step_snag", flag = "snagged", where = { room = "plus:lq02_mesa" } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:lq02_mesa" } },
  },
  -- legends r3: the TRAIL MOUTH at ROAD r5's R3 door (legends/LegendRoad): a rock arch and ledges from the disc's desert
  -- pieces, lanterns, and a lineworkers' fence gate (the disc's outskirt fence-with-door) that stays shut with a line until
  -- the quest's gate holds (the door itself works only then). Road units (x across, z along R3), stood on the land.
  roadMark = {
    room = "plus:road_r3", door = "to_lq02_mesa", open = GATE,
    decor = {
      { "desert.rock_arch", 408, 11440, 90, 1.05 },
      { "desert.rock_ledge", 470, 11362, 0, 1.25 }, { "desert.rock_ledge", 470, 11518, 180, 1.25 },
      { "desert.hoodoo_a", 560, 11330, 0, 1.3 }, { "desert.hoodoo_b", 590, 11560, 40, 1.15 },
      { "desert.rock_cluster", 352, 11372, 20, 1.0 }, { "desert.rock_pair_tall", 356, 11506, 70, 1.0 },
      { "lights.barrel_lantern", 346, 11404, 0, 1.0 }, { "lights.barrel_lantern", 346, 11476, 0, 1.0 },
      { "desert.stone_peak_b", 330, 11420, 0, 1.6 }, { "desert.boulder_j", 336, 11462, 30, 1.2 },
      -- legends r4 (coordinator's r3 review): the lineworkers' fence runs straight across the mouth with the gate seated in
      -- its line (the same disc run as the gate, so the two read as one fence), and a TRAIL FLOOR of the disc's flat desert
      -- rocks and stones from the road edge through the arch (walked over: not solid)
      { "outskirt.fence_run_b", 368, 11392, 90, 0.5 }, { "outskirt.fence_run_b", 368, 11488, 90, 0.5 },
      { "desert.rock_flat_a", 352, 11440, 0, 1.3, solid = false }, { "desert.rock_flat_b", 392, 11446, 40, 1.3, solid = false },
      { "desert.rock_flat_c", 426, 11436, 80, 1.3, solid = false }, { "desert.rock_flat_a", 458, 11444, 150, 1.2, solid = false },
      { "desert.rock_flat_b", 492, 11438, 10, 1.2, solid = false },
      { "desert.stone_a", 386, 11414, 0, 1.0, solid = false }, { "desert.stone_b", 420, 11468, 60, 1.0, solid = false },
      { "desert.stone_c", 470, 11416, 120, 1.0, solid = false }, { "desert.stone_a", 506, 11466, 30, 0.9, solid = false },
    },
    -- legends r4: the gate is the fence's own run (the r3 fence-with-door piece stood tilted beside the line: its door
    -- panel is cut at the Stand's open angle); stood on the land and lit by the road clock (legends/LegendField)
    gate = { id = "lq02_trail_gate", piece = "outskirt.fence_run_b", x = 368, y = 0, z = 11440, f = 90, w = 48, d = 8, scale = 0.5,
      block = { x = 368, z0 = 11360, z1 = 11520, depth = 40 } }, -- legends r5: the shut gate holds (LegendField.roadBlocks)
    trigger = { id = "lq02_trail_mouth", x = 344, z = 11440, w = 12, d = 44, script = "lq02.trail_gate" },
    stop = { id = "watchtower_turnoff", title = "WATCHTOWER MESA TRAIL" },
    signs = { { id = "r3_sign", piece = "original3.village_sign", scale = 1.0, f = 270 } }, -- legends r4: the library board
  },
  -- legends r2: WIRED to COLOSSEUM+ r14's TYPE PUZZLE kit (puzzle/TypePuzzle, kind "type" in rooms/lq02_mesa.lua); the kit's
  -- ORRE RANGERS lend a POKeMON of the type when the party has none (no soft-lock)
  typePuzzles = {
    { id = "earth_junction", wired = true, obstacle = "earth2", type = "GROUND", room = "plus:lq02_mesa", at = "T2 junction box",
      what = "a GROUND-type POKeMON earths the live second junction box: its feed comes alive for routing",
      alt = "no GROUND type in the party: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
    { id = "power_lift", wired = true, obstacle = "liftgen", type = "ELECTRIC", room = "plus:lq02_mesa", at = "T2 -> T3 lift",
      what = "an ELECTRIC-type POKeMON powers the maintenance lift up to the storm platform (a shortcut)",
      alt = "the ramp up to T3 always leads there" },
  },
  scripts = {
    talk_marta = function(p)
      p.speaker("marta")
      if p.flag("done") then p.say("marta_after"); return end
      if not p.flag("asked") then p.say("marta_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      local resolved = p.flag("shadow.snag_sh15") or p.flag("gone")
      if p.flag("beat_liesel") and resolved then
        p.say("marta_thanks"); p.giveItem(208, 1) -- MAGNET (the disc's row)
        if p.flag("shadow.snag_sh15") then p.say("marta_relic") end
        p.setFlag("done"); p.setQuest("done"); return
      end
      if p.flag("beat_liesel") then p.say("marta_lost"); return end
      if p.flag("j1") then p.say("marta_routing"); return end
      p.say("marta_wait")
    end,
    top = function(p) if not p.flag("climbed") then p.setFlag("climbed") end end,
    -- legends r3: the trail mouth on R3 - shut (the fence gate) until the quest's gate holds: say why
    trail_gate = function(p)
      local story, badges = p.discFlag(1101), p.badges()
      local key = p.flag("lq02k.key") or p.flag("asked") or p.flag("climbed") or p.flag("done") -- legends r5: the MAST KEY (or a migrated save)
      if story and badges >= 3 and key then return end
      p.speaker(nil)
      p.say("trail_closed")
      if not story then p.say("trail_closed_story") end
      if badges < 3 then p.say("trail_closed_badges", { have = badges }) end
      if story and badges >= 3 and not key then p.say(p.flag("lq02k.asked") and "trail_closed_key" or "trail_closed_teo") end -- legends r5
    end,
    -- STORM LEAD LIESEL on the storm platform: the double battle (RAIN from the first turn), then the snag outcome
    talk_liesel = function(p)
      p.speaker("liesel")
      if p.flag("beat_liesel") then return end
      if not p.flag("junctions") then p.setFlag("junctions") end
      -- legends12 SCENE: the mesa top - ZAPDOS chained to the relay mast in its own lightning, LIESEL at the console
      scene(p, "scene_reveal", { { eye = { 0, 100, -120 }, at = { 0, 76, -260 }, hold = 0.6 },
        { eye = { -90, 120, -190 }, at = { 20, 90, -275 }, secs = 2.8, hold = 0.6 },
        { eye = { 40, 84, -190 }, at = { 0, 72, -246 }, secs = 1.8, alert = "lq02_liesel" } })
      p.speaker("liesel")
      p.say("liesel_intro")
      -- as LQ01: a snag followed by a lost battle keeps ZAPDOS; LIESEL then fights without it
      local r = p.trainer(p.flag("shadow.snag_sh15") and "liesel2" or "liesel")
      if p.flag("shadow.snag_sh15") and not p.flag("snagged") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_liesel")
      p.speaker("liesel")
      if p.flag("shadow.snag_sh15") then p.setFlag("snagged"); p.say("liesel_snagged")
      else p.setFlag("zapdos_ko"); p.say("liesel_ko") end
      p.speaker(nil)
      p.say("liesel_gone")
    end,
    -- 3.7: leaving the mesa after a knock-out, then coming back = the revisit
    leave = function(p) if p.flag("zapdos_ko") and not p.var("left_after_ko") then p.setVar("left_after_ko", true) end end,
    foot = function(p) if p.flag("zapdos_ko") and not p.flag("revisit") and p.var("left_after_ko") then p.setFlag("revisit") end end,
    talk_eng = function(p)
      p.speaker("eng")
      if p.flag("resnag_done") then return end
      p.say("eng_intro")
      local r = p.trainer("eng")
      if r ~= "won" then return end
      p.setFlag("resnag_done")
      p.speaker(nil)
      if p.flag("shadow.snag_sh15") then p.setFlag("snagged")
      else p.setFlag("gone"); p.say("resnag_lost"); p.say("gone_note") end
    end,
  },
}
