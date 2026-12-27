-- COLOSSEUM+ LEGENDS round 1: LQ03 "The Kiln Car" (MOLTRES; COLOSSEUM_PLUS.md 8 / 9 #10, chapter I7 Freight Line).
-- Gate: the Under's subway ride (disc flag 1101 = the subway door's flag, read only; RECONSTRUCTED as the ride's mark) +
-- three circuit badges (FLASH for B4). Giver: OLD HENNICK (I7's depot caretaker; a disc character by reference, already
-- HM02's giver at the Stand). Villain: KILNER, a Snagem smuggler boss (new).
-- legends r4 - THE QUEST END TO END: IRONHOLLOW RAIL DEPOT (plus:lq03_depot) - the yard's tracks, freight cars and the
-- SWITCH TOWER held by KILNER's smuggler (Shadow ARBOK; beating him opens the tower's stair down) -> THE UNDER B4
-- (plus:lq03_b4, dark: FLASH) under the yard's wall -> up into the walled KILN YARD -> the KILN CAR's red-hot doors: the
-- WATER type puzzle cools them (the ORRE RANGERS lend no POKeMON here: the yard's WATER TOWER VALVE is the second way,
-- legends/LegendField `legendDouse`) -> MOLTRES in the open doorway -> KILNER's double battle, SUNNY DAY as the doors
-- open (LegendPhase start rule) -> snag (kilner2 = the rematch without MOLTRES after a snag-then-loss) / knock-out ->
-- 3.7: a STOKER holds it once more (Lv 53) after Wes has left the depot and come back -> OLD HENNICK's CHARCOAL.
local FIRST = { any = { { flag = "lq18.done" }, { flag = "lq03.asked" }, { flag = "lq03k.asked" }, { credits = true } } } -- cpcred1 (Mew / Mewtwo first: see lq01.lua)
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
  id = "lq03",
  title = "The Kiln Car",
  type = "main",
  legend = "LQ03",
  offer = GATE,
  offerHint = "offer_hint",
  where = { room = "plus:lq03_depot", label = "lq03.where" },
  giver = "hennick",
  -- legends r5 (user 2026-12-17: the legendary areas locked behind KEYS from NEW MAIN QUESTS): the R4 spur gate opens only
  -- with the YARD KEY from the key quest lq03k (plus/legends/LegendKeys ANDs it into roadMark.open); keep = migration
  legendKey = { item = "yard_key", row = 0x7E33, quest = "lq03k", keep = { "lq03.asked", "lq03.car", "lq03.done" } },
  flags = { "scene_reveal", "asked", "car", "tower", "b4", "valve", "doors_cooled", "doors_open", "snagged", "moltres_ko", "revisit", "resnag_done", "gone", "done" },
  speakers = { hennick = { name = "hennick_name", npc = "lq03_hennick" }, kilner = { name = "kilner_name", npc = "lq03_kilner" },
    stoker = { name = "stoker_name", npc = "lq03_stoker" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:lq03_depot" } },
    { id = "yard", text = "step_yard", flag = "car", where = { room = "plus:lq03_depot" } },
    { id = "tower", text = "step_tower", flag = "beat_smuggler", where = { room = "plus:lq03_depot" } },
    { id = "b4", text = "step_b4", flag = "b4", where = { room = "plus:lq03_b4" } },
    { id = "doors", text = "step_doors", flag = "doors_open", where = { room = "plus:lq03_depot" } },
    { id = "kilner", text = "step_kilner", flag = "beat_kilner", where = { room = "plus:lq03_depot" } },
    { id = "snag", text = "step_snag", flag = "snagged", where = { room = "plus:lq03_depot" } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:lq03_depot" } },
  },
  -- legends r3: the DEPOT SPUR's mouth at ROAD r5's R4 door (legends/LegendRoad): the yard's fence (the disc's outskirt
  -- fence runs; legends r4: the gate is a run of the same fence, seated in its line), rusted crates and drums, street
  -- lamps - shut with a line until the quest's gate holds. Road units (x across, z along R4), stood on the land.
  roadMark = {
    room = "plus:road_r4", door = "to_lq03_depot", open = GATE,
    decor = {
      -- legends r4: one low yard fence (the disc's outskirt runs, all one scale) with the gate seated in its line
      { "outskirt.fence_run_b", 404, 1804, 90, 0.5 }, { "outskirt.fence_run_b", 404, 1852, 90, 0.5 },
      { "outskirt.fence_run_b", 404, 1948, 90, 0.5 }, { "outskirt.fence_run_b", 404, 1996, 90, 0.5 },
      { "outskirt.fence_corner", 404, 1776, 0, 0.6 }, { "outskirt.fence_corner", 404, 2024, 180, 0.6 },
      { "lights.street_lamp", 386, 1852, 90, 1.0 }, { "lights.street_lamp", 386, 1948, 90, 1.0 },
      { "pyrite.crate_stack_a", 470, 1830, 20, 1.0 }, { "outskirt.drums_green_trio", 452, 1972, 0, 1.0 },
      { "pyrite.barrel_sheet", 380, 1980, 40, 1.0 }, { "desert.rock_ledge", 560, 1800, 0, 1.3 }, { "desert.rock_ledge", 560, 2000, 180, 1.3 },
    },
    -- legends r4: a run of the same fence as the gate (the r3 fence-with-door piece stood tilted beside the line); stood on
    -- the land and lit by the road clock (legends/LegendField.roadPieces)
    gate = { id = "lq03_spur_gate", piece = "outskirt.fence_run_b", x = 404, y = 0, z = 1900, f = 90, w = 48, d = 8, scale = 0.5,
      block = { x = 404, z0 = 1770, z1 = 2030, depth = 40 } }, -- legends r5: the shut gate holds (LegendField.roadBlocks)
    trigger = { id = "lq03_spur_mouth", x = 384, z = 1900, w = 12, d = 44, script = "lq03.trail_gate" },
    stop = { id = "ironhollow_turnoff", title = "IRONHOLLOW DEPOT SPUR" },
    signs = { { id = "r4_sign_ironhollow", piece = "original3.village_sign", scale = 1.0, f = 270 } },
  },
  typePuzzles = {
    { id = "cool_doors", wired = true, obstacle = "cool_doors", type = "WATER", room = "plus:lq03_depot", at = "the kiln car's doors",
      what = "a WATER-type POKeMON douses the kiln car's red-hot doors so they can be opened",
      alt = "no WATER type: the WATER TOWER's valve (a lever beside the car) floods the car - always there (lend = false)" },
  },
  scripts = {
    talk_hennick = function(p)
      p.speaker("hennick")
      if p.flag("done") then p.say("hennick_after"); return end
      if not p.flag("asked") then p.say("hennick_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      local resolved = p.flag("shadow.snag_sh17") or p.flag("gone")
      if p.flag("beat_kilner") and resolved then
        p.say("hennick_thanks"); p.giveItem(215, 1) -- CHARCOAL (the disc's row)
        if p.flag("shadow.snag_sh17") then p.say("hennick_relic") end
        p.setFlag("done"); p.setQuest("done"); return
      end
      if p.flag("beat_kilner") then p.say("hennick_lost"); return end
      if p.flag("beat_smuggler") then p.say("hennick_tower"); return end
      p.say("hennick_wait")
    end,
    -- legends r3: the depot spur on R4 - shut (the yard's fence gate) until the quest's gate holds: say why
    trail_gate = function(p)
      local story, badges = p.discFlag(1101), p.badges()
      local key = p.flag("lq03k.key") or p.flag("asked") or p.flag("car") or p.flag("done") -- legends r5: the YARD KEY (or a migrated save)
      if story and badges >= 3 and key then return end
      p.speaker(nil)
      p.say("spur_closed")
      if not story then p.say("spur_closed_story") end
      if badges < 3 then p.say("spur_closed_badges", { have = badges }) end
      if story and badges >= 3 and not key then p.say(p.flag("lq03k.asked") and "spur_closed_key" or "spur_closed_dorrit") end -- legends r5
    end,
    -- the kiln yard's fence: the hot car seen through it (step 2)
    car = function(p)
      if p.flag("car") then return end
      p.speaker(nil); p.say("car_look"); p.setFlag("car")
    end,
    b4 = function(p) if not p.flag("b4") then p.setFlag("b4"); p.speaker(nil); p.say("b4_under_yard") end end,
    -- in front of the car once its doors are cool: they open (MOLTRES in the doorway)
    doors = function(p)
      if not (p.flag("doors_cooled") or p.flag("valve")) then return end
      if not p.flag("doors_open") then p.setFlag("doors_open"); p.speaker(nil); p.say("doors_open") end
    end,
    -- SMUGGLER BOSS KILNER at the kiln car: the double battle (SUNNY DAY as the doors open), then the snag outcome
    talk_kilner = function(p)
      p.speaker("kilner")
      if p.flag("beat_kilner") then p.say("kilner_beaten"); return end
      if not p.flag("doors_open") then p.say("kilner_shut"); return end
      -- legends12 SCENE: the kiln car's doors open - MOLTRES in the furnace glow, KILNER at the car
      scene(p, "scene_reveal", { { eye = { 40, 36, -110 }, at = { 40, 16, -214 }, hold = 0.6 },
        { eye = { -50, 52, -130 }, at = { 40, 22, -214 }, secs = 2.6, hold = 0.5 },
        { eye = { 30, 30, -130 }, at = { -14, 18, -176 }, secs = 1.6, alert = "lq03_kilner" } })
      p.speaker("kilner")
      p.say("kilner_intro")
      -- as LQ01 / LQ02: a snag followed by a lost battle keeps MOLTRES; KILNER then fights without it
      local r = p.trainer(p.flag("shadow.snag_sh17") and "kilner2" or "kilner")
      if p.flag("shadow.snag_sh17") and not p.flag("snagged") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_kilner")
      p.speaker("kilner")
      if p.flag("shadow.snag_sh17") then p.setFlag("snagged"); p.say("kilner_snagged")
      else p.setFlag("moltres_ko"); p.say("kilner_ko") end
      p.speaker(nil)
      p.say("kilner_gone")
    end,
    -- 3.7: leaving the depot after a knock-out, then coming back = the revisit
    leave = function(p) if p.flag("moltres_ko") and not p.var("left_after_ko") then p.setVar("left_after_ko", true) end end,
    foot = function(p) if p.flag("moltres_ko") and not p.flag("revisit") and p.var("left_after_ko") then p.setFlag("revisit") end end,
    talk_stoker = function(p)
      p.speaker("stoker")
      if p.flag("resnag_done") then return end
      p.say("stoker_intro")
      local r = p.trainer("stoker")
      if r ~= "won" then return end
      p.setFlag("resnag_done")
      p.speaker(nil)
      if p.flag("shadow.snag_sh17") then p.setFlag("snagged")
      else p.setFlag("gone"); p.say("resnag_lost"); p.say("gone_note") end
    end,
  },
}
