-- COLOSSEUM+ DAYNIGHT round 1: CIPHER RAIDS (COLOSSEUM_PLUS.md 44.5) - a world event on a schedule (daynight/CipherRaid) and the
-- side quest that counts them. Cipher's leftover cells take a town building for a few hours (PHENAC MART, AGATE MART, the STAND's
-- DINER); two lookouts at the door, a peon inside, a RAID CAPTAIN at the back. The takeover gets a scene the first time Wes is in
-- the town during that raid (dnraid.reveal), the captain an intro and an escape scene. Rewards per raid; after three, the
-- shopkeepers' guild sends its thanks (the EXP. SHARE).
local NUGGET, ULTRA_BALL, EXP_SHARE = 110, 2, 182 -- (the disc's item rows by number)
-- the live raid as daynight/CipherRaid.tick publishes it (+ vars "dnraid.cur_target" / "dnraid.cur_occ"; scripts have no require)
local function cur(p, id)
  if p.var("cur_target") == id and p.var("cur_occ") then return { target = id, occ = p.var("cur_occ") } end
  return nil
end
-- the captain's room door (where he runs) per target: x, z in the building's room
local DOOR = { phenac_mart = { 0, 58 }, agate_mart = { 30, 30 }, stand_diner = { -50, 24 } }
-- daynight3: the captain's two-shots are taken from the room's OPEN side (from = 0: the disc camera's own side - the
-- south of every disc interior is open; r2's free two-shot looked over the Stand counter's low wall). (daynight2: the captain's facing (overlays/*_shop_1F_dn.lua) - his shots are taken from the room side he faces, close, so
-- the camera stays inside the building (r1's "wide" smoke shot pulled out past the walls into the void)
local FACE = { phenac_mart = 0, agate_mart = 90, stand_diner = 270 }
local ELEV = { phenac_mart = 24, agate_mart = 24, stand_diner = 40 } -- daynight4: the diner from high above (its open south edge never in frame)
local DIST = { stand_diner = 40 } -- daynight4: (close: the frame is all floor and booths) -- daynight3: the narrow diner looked down on (its open south edge left half the frame black)
local SHORT = { phenac_mart = "pm", agate_mart = "am", stand_diner = "sd" }

-- daynight4: the STAND diner's captain lines keep the room's own camera (its default view fills the frame; every scene
-- camera there either saw past the room's open south edge or was pulled into the booths' pillar by the guard)
local function scene(p, target, shots)
  if target ~= "stand_diner" or not p.lock then return p.scenePlay(nil, shots) end
  p.lock()
  for _, s in ipairs(shots) do
    if s.alert and p.alert then p.alert(s.alert); p.wait(0.7) end
    if s.shake and p.sceneShake then p.sceneShake(s.shake, 0.8); p.wait(0.6) end
    if s.say then p.speaker(s.who); p.say(s.say) end
  end
  p.unlock()
  return true
end

local function captain(target)
  local s = SHORT[target]
  local npc = "dnr_" .. target .. "_captain"
  return function(p)
    local c = cur(p, target)
    if not c then return end
    if p.flag("clr_" .. c.occ) then return end
    p.speaker("captain_" .. s)
    scene(p, target, {
      { on = { "player", npc }, frame = "two", from = 0, elev = ELEV[target], dist = DIST[target], fixed = true, alert = npc, say = "cap_intro_" .. s, who = "captain_" .. s }, -- daynight2
      { on = { "player", npc }, frame = "two", secs = 1.0, say = "cap_dare", who = "captain_" .. s },
    })
    local r = p.trainer(s .. "_captain")
    if r ~= "won" then p.speaker("captain_" .. s); p.say("cap_won"); return end
    -- the defeat and the escape
    scene(p, target, {
      { on = { "player", npc }, frame = "two", from = 0, elev = ELEV[target], dist = DIST[target], fixed = true, say = "cap_lose_" .. s, who = "captain_" .. s }, -- daynight2
    })
    p.setVar("smoke", target) -- daynight2: DayNight.tick bursts a smoke ball at the captain (scripts have no require)
    scene(p, target, {
      { on = { "player", npc }, frame = "two", from = 0, elev = ELEV[target] + 2, dist = DIST[target], fixed = true, secs = 0.6, shake = 0.4, hold = 0.9, say = "cap_smoke" }, -- daynight2: close, inside the room
    })
    local d = DOOR[target]
    p.lock()
    p.walk(npc, d[1], d[2])
    p.fade("out", 0.35)
    p.setFlag("clr_" .. c.occ)
    p.wait(0.3)
    p.fade("in", 0.35)
    p.unlock()
    p.speaker(nil)
    p.say("cleared_" .. s)
    p.giveItem(NUGGET, 1); p.giveItem(ULTRA_BALL, 2)
    local n = (p.var("clears") or 0) + 1
    p.setVar("clears", n)
    if not p.flag("first") then p.setFlag("first"); if p.quest() ~= "active" then p.setQuest("active") end end
    if n >= 3 and not p.flag("three") then
      p.setFlag("three")
      p.say("guild_thanks")
      p.giveItem(EXP_SHARE, 1)
      p.setFlag("done"); p.setQuest("done")
    elseif n < 3 then p.say("raid_count", { n = 3 - n }) end
  end
end

local function witness(target)
  local s = SHORT[target]
  return function(p)
    local c = cur(p, target)
    if not c or p.flag("clr_" .. c.occ) then return end
    p.speaker("witness_" .. s)
    p.say("witness_" .. s)
  end
end

return {
  kind = "quest",
  id = "dnraid",
  title = "Cipher Raids",
  type = "side",
  chapter = "I2",
  offer = { flag = "road_r2.block_cleared" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  flags = { "first", "three", "done" },
  vars = { "clears" },
  speakers = {
    captain_pm = { name = "captain_pm_name", npc = "dnr_phenac_mart_captain" },
    captain_am = { name = "captain_am_name", npc = "dnr_agate_mart_captain" },
    captain_sd = { name = "captain_sd_name", npc = "dnr_stand_diner_captain" },
    witness_pm = { name = "witness_pm_name", npc = "dnr_phenac_mart_witness" },
    witness_am = { name = "witness_am_name", npc = "dnr_agate_mart_witness" },
    witness_sd = { name = "witness_sd_name", npc = "dnr_stand_diner_witness" },
  },
  steps = {
    { id = "first", text = "step_first", flag = "first" },
    { id = "three", text = "step_three", flag = "three" },
  },
  scripts = {
    -- the takeover: the first time Wes is in the raided town during this raid (CipherRaid.tick starts it)
    reveal = function(p, arg)
      local target = arg and arg.target
      local c = target and cur(p, target)
      if not c or p.flag("clr_" .. c.occ) or p.flag("seen_" .. c.occ) then return end
      local s = SHORT[target]
      local g1, g2, w = "dnr_" .. target .. "_g1", "dnr_" .. target .. "_g2", "dnr_" .. target .. "_witness"
      p.scenePlay("seen_" .. c.occ, {
        { on = { g1, g2 }, frame = "medium", from = target == "agate_mart" and 0 or 30, elev = target == "agate_mart" and 32 or 20, say = "reveal_" .. s }, -- daynight3: Agate's from the south, higher (the terrace edge hid them) -- daynight2: medium (the wide one lost the lookouts in Agate)
        { on = g1, frame = "medium", secs = 1.4, alert = g1, say = "reveal_guard", who = nil },
        { on = { "player", w }, frame = "two", secs = 1.2, say = "witness_" .. s, who = "witness_" .. s },
      }, { skip = true })
      if p.quest() ~= "active" and not p.flag("done") then p.setQuest("active") end
    end,
    captain_pm = captain("phenac_mart"), captain_am = captain("agate_mart"), captain_sd = captain("stand_diner"),
    witness_pm = witness("phenac_mart"), witness_am = witness("agate_mart"), witness_sd = witness("stand_diner"),
  },
}
