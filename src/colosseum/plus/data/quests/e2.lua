-- COLOSSEUM+ POSTGAME round 1: chapter E2 "Recovery Squad" - its MAIN quest (COLOSSEUM_PLUS.md 3.5 E2, 3.7, 9 #11).
-- Gate: E1 done (SABLE at the Outskirt Stand). Giver: SABLE (the signals officer turned informant, I6).
-- The story: the Cipher survivors who walked out of Realgam call themselves the RECOVERY SQUAD; BRASK (I3, "always finds
-- the back door") runs EIGHT hidden CELLS across Orre where they keep the Shadow POKeMON Cipher lost - and the ones they
-- are still making - for sale. SABLE knows the first; every cell's LEDGER names the next (and SABLE's mail confirms it):
--   1 THE FUEL CELLAR      under the Outskirt Stand's old fuel tanks (S1_out)      LIDA / RUSK (Shadow SCYTHER sh72)
--   2 THE COLD STORE       Pyrite's ice house (M2_out)                             NOLA / VOSS (Shadow DRATINI sh20)
--   3 THE ROOT CELLAR      off R5 just out of Agate (a root arch; road mouth)      FERN / HOLLE (Shadow PARASECT sh78)
--   4 THE QUARRY HUT       off R5 below Mt. Battle (a rock-arch adit; road mouth)  TOBE / GARNET (Shadow BAGON sh21)
--      -> E2 PART 1 (`e2.part1`: E3 SNAGEM REGROUPS may open from here - the cell's ledger names the gang's rebuilt hideout)
--   5 THE PUMP ROOM        Pyrite's old sump house (M2_out)                           IRA / MOTT (Shadow SHELGON sh74; two
--                                                                                  RECOVERY slots: the "lost" cages)
--   6 THE ROAD DEPOT       off R2 just out of Pyrite (a crew depot; road mouth)    WYN / ESKER (Shadow BELDUM sh22)
--   7 DACE's SCRAP SHACK   off R1 just outside Phenac (a scrap door; road mouth)   SKIV / DACE (Shadow METANG sh75; the
--                                                                                  THIRD EGG from I1)
--   8 BRASK's PIT          the Cipher Lab's mesa (D1_out)                          ROLF / BRASK (Shadow SCIZOR sh23; a
--                                                                                  double, two RECOVERY slots; escapes)
-- Every CELL BOSS is a RECOVERY holder (trainers/e2.lua: the 3.7 rows still owed AND the gone ones come back, cell by cell,
-- until snagged - plus/postgame/Recovery). Each cell: a cell hand at the door (sight), a puzzle that opens the cage block
-- (TYPE PUZZLE kit or a cell machine: P1 STEEL plate over the drained pit, P2 FIRE on the chiller's ice, P3 PSYCHIC float
-- blocks over the root pit, P4 ROCK rubble, P5 the SUMP VALVES, P6 ELECTRIC generator -> the shutter, P7 DARK on DACE's
-- shadow curtain, P8 the SQUAD CODE: one digit from each of the ledgers of cells 3, 5 and 7 - RUI remembers them too, never
-- a soft-lock), the cell boss, the captive's cage + the LEDGER (the next cell; a reward). A FIRST-AID KIT at each door.
-- The END (E2 DONE, `e2.done`): SABLE on the mesa outside BRASK's pit - what the squad's last ledger says: a WATER BOARD
-- pump house on this same mesa that draws power at night (E17 THE UMBRAL WORKS: TAMSIN), the Snagem hideout lit again (E3),
-- wells running dry in the south (E4 THE DRY SEASON). E3 / E4 / E17 are NOT built here; they only read e2.part1 / e2.done.
local OFFER = { flag = "e1.done" }
-- postgame2 (the user's cutscene rule, 2026-12-18): a short field scene in the game's style - the scene lock, letterbox
-- bars, the scene camera (plus/space/SpaceScene: p.sceneCam / p.sceneEnd) along `shots`, the "!" over a person, lines;
-- once per `flag` (none can be replayed, so no skip; SpaceScene lets the camera go by itself if the script ends early).
local function scene(p, flag, shots)
  if not (p.sceneCam and p.lock) then return false end -- (an api without the scene tools: the beat's lines only)
  if flag then
    if p.flag(flag) then return false end
    p.setFlag(flag)
  end
  p.lock(); p.wait(0.2); p.sceneBars(true)
  for i, s in ipairs(shots) do
    p.sceneCam({ eye = s.eye, at = s.at, on = s.on, frame = s.frame, from = s.from, elev = s.elev, dist = s.dist, secs = (i == 1) and 0 or (s.secs or 1.6) }) -- postgame3: a shot may name its subject (plus/scene/SceneCam)
    p.wait(((i == 1) and 0 or (s.secs or 1.6)) + (s.hold or 0.5))
    if s.alert then p.alert(s.alert); p.wait(0.7) end
    if s.shake and p.sceneShake then p.sceneShake(s.shake, 0.8); p.wait(0.8) end
    if s.walk then p.walk(s.walk[1], s.walk[2], s.walk[3]) end
    if s.say then p.speaker(s.who); p.say(s.say) end
  end
  p.sceneEnd(0.8); p.wait(0.9); p.sceneBars(false); p.unlock()
  return true
end
-- the cells: room, the entrance (outdoor room + spot), the cell boss
local CELLS = {
  { room = "plus:e2_cellar", out = "S1_out" },
  { room = "plus:e2_coldstore", out = "M2_out" },
  { room = "plus:e2_rootcellar", out = "plus:road_r5" },
  { room = "plus:e2_quarry", out = "plus:road_r5" },
  { room = "plus:e2_pumproom", out = "M2_out" },
  { room = "plus:e2_depot", out = "plus:road_r2" },
  { room = "plus:e2_shack", out = "plus:road_r1" },
  { room = "plus:e2_pit", out = "D1_out" },
}
local BOSS = { "rusk", "voss", "holle", "garnet", "mott", "esker", "dace", "brask" }
-- the captive in each cell's cage (disc species rows by reference): goes home once the cell is cracked
local CAPTIVE = { 77, 86, 43, 74, 54, 177, 216, 58 }
local REWARD = { { 19, 1 }, { 64, 1 }, { 25, 1 }, { 65, 1 }, { 69, 1 }, { 66, 1 }, { 67, 1 }, { 71, 1 } } -- FULL RESTORE, PROTEIN, MAX REVIVE, IRON, PP UP, CARBOS, CALCIUM, PP MAX
-- P8's code: one digit from the ledgers of cells 3, 5 and 7
local CODE = { 4, 7, 2 }
local DIGITS = { "2", "4", "7", "9" }
local function digitIx(d) for i, s in ipairs(DIGITS) do if tonumber(s) == d then return i end end return 1 end

-- postgame2: BRASK's escape - BRASK (the subject), then the floor hatch by the cage block he drops through
-- postgame3: by SUBJECT (SceneCam) - the eye / at pairs framed the pit's floor beside him, BRASK half out of frame
local BRASK_SHOTS = { { on = "e2_brask", frame = "medium", from = 20, hold = 0.4, alert = "e2_brask" },
  { on = { "e2_brask", "cage_2" }, frame = "two", from = 35, secs = 1.4, hold = 0.4, shake = 1.0, say = "brask_escape" } }
local function boss(p, n)
  local id = BOSS[n]
  p.speaker(id)
  if p.flag("beat_" .. id) then p.say(id .. "_done"); return end
  if n == 8 and not p.flag("code") then p.say("brask_wait"); return end
  p.say(id .. "_intro")
  local r = p.trainer(id)
  if r ~= "won" then return end
  p.speaker(id); p.say(id .. "_beaten")
  if n == 8 then
    -- postgame2: BRASK's escape as a scene - he backs off to the floor hatch by the cage block, the lights shake, gone
    scene(p, "scene_brask", BRASK_SHOTS)
    p.setFlag("beat_" .. id)
    if not p.sceneCam then p.speaker(nil); p.say("brask_escape") end
    p.speaker("rui"); p.say("rui_brask")
    return
  end
  p.setFlag("beat_" .. id)
end
-- the cage + the ledger: the captive goes home, the ledger names the next cell, the reward
local function ledger(p, n)
  p.speaker(nil)
  if p.flag("c" .. n) then p.say("ledger_read_" .. n); return end
  if not p.flag("beat_" .. BOSS[n]) then p.say("cage_locked"); return end
  p.say("cage_open_" .. n)
  p.setFlag("c" .. n)
  p.giveItem(REWARD[n][1], REWARD[n][2])
  p.say("ledger_" .. n)
  if n == 4 then p.setFlag("part1") end
  if n == 8 then p.speaker("rui"); p.say("rui_end") end
end

return {
  kind = "quest",
  id = "e2",
  title = "Recovery Squad",
  type = "main",
  chapter = "E2",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "S1_out", x = 150, z = 44, label = "e2.where" },
  giver = "sable",
  flags = { "asked", "seen1", "seen2", "seen3", "seen4", "seen5", "seen6", "seen7", "seen8",
    "beat_rusk", "beat_voss", "beat_holle", "beat_garnet", "beat_mott", "beat_esker", "beat_dace", "beat_brask",
    "c1", "c2", "c3", "c4", "c5", "c6", "c7", "c8", "part1", "drained", "code", "egg", "egg_waiting", "done", "scene_brask", "scene_end" },
  cells = CELLS, captives = CAPTIVE,
  speakers = {
    sable = { name = "sable_name", npc = "e2_sable" },
    sable_end = { name = "sable_name", npc = "e2_sable_end" },
    rui = { name = "rui_name" },
    rusk = { name = "rusk_name", npc = "e2_rusk" },
    voss = { name = "voss_name", npc = "e2_voss" },
    holle = { name = "holle_name", npc = "e2_holle" },
    garnet = { name = "garnet_name", npc = "e2_garnet" },
    mott = { name = "mott_name", npc = "e2_mott" },
    esker = { name = "esker_name", npc = "e2_esker" },
    dace = { name = "dace_name", npc = "e2_dace" },
    brask = { name = "brask_name", npc = "e2_brask" },
  },
  -- SABLE's intel, cell by cell (PlusMail: arrives at rest in the field once the ledger is read)
  mails = {
    { id = "cell2", from = "sable_name", subject = "mail_cell2_subject", body = "mail_cell2_body", when = { flag = "e2.c1" } },
    { id = "cell3", from = "sable_name", subject = "mail_cell3_subject", body = "mail_cell3_body", when = { flag = "e2.c2" } },
    { id = "cell4", from = "sable_name", subject = "mail_cell4_subject", body = "mail_cell4_body", when = { flag = "e2.c3" } },
    { id = "cell5", from = "sable_name", subject = "mail_cell5_subject", body = "mail_cell5_body", when = { flag = "e2.c4" } },
    { id = "cell6", from = "sable_name", subject = "mail_cell6_subject", body = "mail_cell6_body", when = { flag = "e2.c5" } },
    { id = "cell7", from = "sable_name", subject = "mail_cell7_subject", body = "mail_cell7_body", when = { flag = "e2.c6" } },
    { id = "cell8", from = "sable_name", subject = "mail_cell8_subject", body = "mail_cell8_body", when = { flag = "e2.c7" } },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "S1_out", x = 150, z = 44 } },
    { id = "c1", text = "step_c1", flag = "c1", where = { room = "S1_out", x = 190, z = 46 } },
    { id = "c2", text = "step_c2", flag = "c2", where = { room = "M2_out", x = 60, z = -316.5 } }, -- townfit4 -- townfit3: the icehouse moved
    { id = "c3", text = "step_c3", flag = "c3", where = { room = "plus:road_r5", x = 300, z = 1800 } },
    { id = "c4", text = "step_c4", flag = "c4", where = { room = "plus:road_r5", x = 320, z = 24900 } },
    { id = "c5", text = "step_c5", flag = "c5", where = { room = "M2_out", x = -110, z = -238 } }, -- townfit3: the sump moved
    { id = "c6", text = "step_c6", flag = "c6", where = { room = "plus:road_r2", x = 304, z = 24900 } },
    { id = "c7", text = "step_c7", flag = "c7", where = { room = "plus:road_r1", x = 330, z = 18560 } },
    { id = "c8", text = "step_c8", flag = "c8", where = { room = "D1_out", x = -150, z = -64 } },
    { id = "end", text = "step_end", flag = "done", where = { room = "D1_out", x = -106, z = -46 } },
  },
  -- the cells reached FROM A ROAD (plus/postgame/CellKit.applyMarks: legends/LegendRoad's roadMark + newDoor per cell, its
  -- way-back entry reserved by key): road units - x across (+x = the rider's left), z along from the road's first place.
  -- Disc pieces BY REFERENCE stood on the land; the squad's fence across each mouth until the intel names it.
  cellMarks = {
    { cell = 3, room = "plus:road_r5", door = "to_e2_rootcellar", open = { flag = "e2.c2" },
      newDoor = { x = 300, y = 0, z = 1800, r = 14, h = 4000, to = { room = "plus:e2_rootcellar", entry = 1 } },
      newEntry = { at = { 236, 0, 1800, 270 }, backDoor = { room = "plus:e2_rootcellar", door = "to_out" } },
      decor = {
        { "agate.root_arch", 318, 1800, 270, 0.9 } --[[ postgame2: behind the door (it stood ON the door spot) ]], { "relic_forest.root_curl", 306, 1752, 0, 0.8 }, { "relic_forest.root_snake", 306, 1850, 180, 0.8 },
        { "agate.stump", 280, 1730, 0, 0.7 }, { "pyrite.barrel", 270, 1866, 0, 1.0 }, { "interiors.barrel_crate", 284, 1876, 30, 0.9 },
        { "lights.barrel_lantern", 262, 1772, 0, 1.0 }, { "lights.barrel_lantern", 262, 1828, 0, 1.0 }, { "original3.signpost_old", 240, 1860, 300, 1.1 },
        { "mt_battle.bush_a", 330, 1710, 0, 1.0 }, { "mt_battle.fern_cluster_a", 320, 1890, 0, 1.0 }, { "relic_forest.rock_moss_a", 340, 1780, 0, 0.8 },
      },
      gate = { id = "e2_c3_gate", piece = "outskirt.fence_run_b", x = 256, y = 0, z = 1800, f = 90, w = 48, d = 8, scale = 0.5,
        block = { x = 256, z0 = 1750, z1 = 1850, depth = 30 } },
      trigger = { id = "e2_c3_line", x = 240, z = 1800, w = 12, d = 40, script = "e2.locked", when = { flag = "e2.c2", is = false } } },
    { cell = 4, room = "plus:road_r5", door = "to_e2_quarry", open = { flag = "e2.c3" },
      newDoor = { x = 304, y = 0, z = 24900, r = 14, h = 4000, to = { room = "plus:e2_quarry", entry = 1 } },
      newEntry = { at = { 256, 0, 24900, 270 }, backDoor = { room = "plus:e2_quarry", door = "to_out" } },
      decor = {
        { "desert.rock_arch", 320, 24900, 270, 0.9 }, { "bk_under.door_frame", 316, 24900, 270, 1.0 }, { "desert.rock_ledge", 340, 24836, 0, 1.0 },
        { "desert.rock_ledge", 340, 24966, 180, 1.0 }, { "desert.boulder_c", 290, 24840, 0, 0.8 }, { "pyrite.crates_low", 282, 24966, 270, 0.9 },
        { "pyrite.barrel_group", 290, 24982, 0, 0.8 }, { "outskirt.crate_wheel", 294, 24826, 270, 0.9 },
        { "lights.barrel_lantern", 282, 24872, 0, 1.0 }, { "lights.barrel_lantern", 282, 24928, 0, 1.0 }, { "original3.signpost_old", 260, 24960, 300, 1.1 },
      },
      gate = { id = "e2_c4_gate", piece = "outskirt.fence_run_b", x = 276, y = 0, z = 24900, f = 90, w = 48, d = 8, scale = 0.5,
        block = { x = 276, z0 = 24850, z1 = 24950, depth = 30 } },
      trigger = { id = "e2_c4_line", x = 260, z = 24900, w = 12, d = 40, script = "e2.locked", when = { flag = "e2.c3", is = false } } },
    { cell = 6, room = "plus:road_r2", door = "to_e2_depot", open = { flag = "e2.c5" },
      newDoor = { x = 304, y = 0, z = 24900, r = 14, h = 4000, to = { room = "plus:e2_depot", entry = 1 } },
      newEntry = { at = { 240, 0, 24900, 270 }, backDoor = { room = "plus:e2_depot", door = "to_out" } },
      decor = {
        { "bk_under.door_frame", 316, 24900, 270, 1.1 }, { "desert.rock_ledge", 340, 24836, 0, 1.0 }, { "desert.rock_ledge", 340, 24966, 180, 1.0 },
        { "pyrite.crate_stack_a", 290, 24840, 270, 0.7 }, { "cipher_lab.steel_cylinders", 292, 24960, 0, 0.7 }, { "pyrite.crates_low", 270, 24826, 0, 0.8 },
        { "lights.street_lamp", 276, 24850, 0, 1.2 }, { "lights.barrel_lantern", 282, 24872, 0, 1.0 }, { "lights.barrel_lantern", 282, 24928, 0, 1.0 },
        { "original3.signpost_old", 256, 24972, 300, 1.1 }, { "outskirt.drums_green_pair", 300, 24984, 0, 0.9 },
      },
      gate = { id = "e2_c6_gate", piece = "outskirt.fence_run_b", x = 272, y = 0, z = 24900, f = 90, w = 48, d = 8, scale = 0.5,
        block = { x = 272, z0 = 24850, z1 = 11350, depth = 30 } },
      trigger = { id = "e2_c6_line", x = 256, z = 24900, w = 12, d = 40, script = "e2.locked", when = { flag = "e2.c5", is = false } } },
    { cell = 7, room = "plus:road_r1", door = "to_e2_shack", open = { flag = "e2.c6" },
      newDoor = { x = 316, y = 0, z = 18560, r = 14, h = 4000, to = { room = "plus:e2_shack", entry = 1 } },
      newEntry = { at = { 266, 0, 18560, 270 }, backDoor = { room = "plus:e2_shack", door = "to_out" } },
      decor = {
        { "bk_under.door_frame", 330, 18560, 270, 1.1 }, { "outskirt.door_panel", 334, 18560, 270, 1.0 }, { "original2.scrap_fence", 330, 18520, 90, 1.0 },
        { "original2.scrap_fence", 330, 18600, 90, 1.0 }, { "snagem.scrap_block", 310, 18502, 20, 0.6 }, { "snagem.scrap_plate", 308, 18620, 80, 0.8 },
        { "outskirt.drums_green_pair", 296, 18502, 0, 1.0 }, { "outskirt.wagon_wheel", 300, 18632, 30, 0.9 }, { "original2.scrap_pile", 360, 18480, 0, 0.6 },
        { "lights.barrel_lantern", 298, 18536, 0, 1.0 }, { "lights.barrel_lantern", 298, 18584, 0, 1.0 }, { "original3.signpost_old", 274, 18620, 240, 1.1 },
      },
      gate = { id = "e2_c7_gate", piece = "outskirt.fence_run_b", x = 288, y = 0, z = 18560, f = 90, w = 48, d = 8, scale = 0.5,
        block = { x = 288, z0 = 18510, z1 = 18610, depth = 30 } },
      trigger = { id = "e2_c7_line", x = 272, z = 18560, w = 12, d = 40, script = "e2.locked", when = { flag = "e2.c6", is = false } } },
  },
  typePuzzles = {
    { id = "p1", wired = true, obstacle = "e2_p1_plate", type = "STEEL", room = "plus:e2_cellar", at = "the drained fuel pit before the cage block",
      what = "a STEEL-type POKeMON lays its own plating over the pit", alt = "no STEEL type: the ORRE RANGERS' loan POKeMON" },
    { id = "p2", wired = true, obstacle = "e2_p2_ice", type = "FIRE", room = "plus:e2_coldstore", at = "the chiller's ice wall across the cage aisle",
      what = "a FIRE-type POKeMON melts the wall", alt = "no FIRE type: the loan POKeMON" },
    { id = "p3", wired = true, obstacle = "e2_p3_float", type = "PSYCHIC", room = "plus:e2_rootcellar", at = "the root pit (the cellar's floor gave way)",
      what = "a PSYCHIC-type POKeMON lifts the fallen slabs into a path", alt = "no PSYCHIC type: the loan POKeMON" },
    { id = "p4", wired = true, obstacle = "e2_p4_rubble", type = "ROCK", room = "plus:e2_quarry", at = "the rockfall the squad brought down behind the hut",
      what = "a ROCK-type POKeMON shoulders the rubble aside", alt = "no ROCK type: the loan POKeMON" },
    { id = "p6", wired = true, obstacle = "e2_p6_gen", type = "ELECTRIC", room = "plus:e2_depot", at = "the dead shutter generator",
      what = "an ELECTRIC-type POKeMON starts it: the shutter rolls up", alt = "no ELECTRIC type: the loan POKeMON" },
    { id = "p7", wired = true, obstacle = "e2_p7_curtain", type = "DARK", room = "plus:e2_shack", at = "DACE's shadow curtain (a Shadow move's residue on a tarp)",
      what = "a DARK-type POKeMON swallows the shadow: the tarp is just a tarp", alt = "no DARK type: the loan POKeMON" },
  },
  scripts = {
    -- SABLE at the Outskirt Stand: the first door
    talk_sable = function(p)
      p.speaker("sable")
      if p.flag("asked") then
        local n = p.pgMissing()
        p.say(n > 0 and "sable_wait_count" or "sable_wait", { n = n })
        return
      end
      p.say("sable_ask")
      p.setFlag("asked"); p.setQuest("active")
      p.say("sable_first")
      p.speaker("rui"); p.say("rui_first")
    end,
    -- an entrance before the intel has named it
    locked = function(p) p.speaker(nil); p.say("door_unknown") end,
    -- inside: the first look of each cell
    in1 = function(p) if not p.flag("seen1") then p.setFlag("seen1"); p.speaker(nil); p.say("in_1") end end,
    in2 = function(p) if not p.flag("seen2") then p.setFlag("seen2"); p.speaker(nil); p.say("in_2") end end,
    in3 = function(p) if not p.flag("seen3") then p.setFlag("seen3"); p.speaker(nil); p.say("in_3") end end,
    in4 = function(p) if not p.flag("seen4") then p.setFlag("seen4"); p.speaker(nil); p.say("in_4") end end,
    in5 = function(p) if not p.flag("seen5") then p.setFlag("seen5"); p.speaker(nil); p.say("in_5"); p.speaker("rui"); p.say("rui_5") end end,
    in6 = function(p) if not p.flag("seen6") then p.setFlag("seen6"); p.speaker(nil); p.say("in_6") end end,
    in7 = function(p) if not p.flag("seen7") then p.setFlag("seen7"); p.speaker(nil); p.say("in_7") end end,
    in8 = function(p) if not p.flag("seen8") then p.setFlag("seen8"); p.speaker(nil); p.say("in_8"); p.speaker("rui"); p.say("rui_8") end end,
    -- the squad's own first-aid kit by each cell's door
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    talk_rusk = function(p) boss(p, 1) end,
    talk_voss = function(p) boss(p, 2) end,
    talk_holle = function(p) boss(p, 3) end,
    talk_garnet = function(p) boss(p, 4) end,
    talk_mott = function(p) boss(p, 5) end,
    talk_esker = function(p) boss(p, 6) end,
    talk_brask = function(p) boss(p, 8) end,
    -- DACE (cell 7): the boss, then the third egg he "kept for a buyer"
    talk_dace = function(p)
      boss(p, 7)
      if not p.flag("beat_dace") or p.flag("egg") then return end
      p.speaker("dace"); p.say("dace_egg")
      local got = p.giveEgg(175) -- TOGEPI (the disc's species row): the third egg CORRA lost on the Phenac road (I1)
      if got and got ~= "full" then
        p.setFlag("egg"); p.setFlag("egg_waiting", false)
        p.speaker(nil); p.say("got_egg")
      else
        p.setFlag("egg_waiting")
        p.speaker(nil); p.say("egg_full")
      end
    end,
    -- the egg crate (cell 7) when the party had no room
    egg_crate = function(p)
      p.speaker(nil)
      if p.flag("egg") or not p.flag("egg_waiting") then p.say("crate_empty"); return end
      local got = p.giveEgg(175)
      if got and got ~= "full" then p.setFlag("egg"); p.setFlag("egg_waiting", false); p.say("got_egg") else p.say("egg_full") end
    end,
    look_brask = function(p) scene(p, nil, BRASK_SHOTS) end, -- (look runs: the scene alone)
    ledger1 = function(p) ledger(p, 1) end,
    ledger2 = function(p) ledger(p, 2) end,
    ledger3 = function(p) ledger(p, 3) end,
    ledger4 = function(p) ledger(p, 4) end,
    ledger5 = function(p) ledger(p, 5) end,
    ledger6 = function(p) ledger(p, 6) end,
    ledger7 = function(p) ledger(p, 7) end,
    ledger8 = function(p) ledger(p, 8) end,
    -- P5 THE SUMP VALVES (cell 5): the cage block stands in black water; two valves, one pump - drain it.
    -- A = the inlet (OPEN / SHUT), B = the drain (OPEN / SHUT); the pump runs only with the inlet SHUT and the drain OPEN.
    -- Starts A OPEN / B SHUT. Any order, any time, until it drains: never a soft-lock.
    valveA = function(p)
      p.speaker(nil)
      if p.flag("drained") then p.say("valve_done"); return end
      local a = p.var("vA") or 1
      p.say(a == 1 and "valveA_open" or "valveA_shut")
      if not p.yesno("valve_ask") then return end
      p.setVar("vA", 1 - a)
      p.say(a == 1 and "valveA_turned_shut" or "valveA_turned_open")
    end,
    valveB = function(p)
      p.speaker(nil)
      if p.flag("drained") then p.say("valve_done"); return end
      local b = p.var("vB") or 0
      p.say(b == 1 and "valveB_open" or "valveB_shut")
      if not p.yesno("valve_ask") then return end
      p.setVar("vB", 1 - b)
      p.say(b == 1 and "valveB_turned_shut" or "valveB_turned_open")
    end,
    pump = function(p)
      p.speaker(nil)
      if p.flag("drained") then p.say("pump_done"); return end
      p.say("pump_look")
      if not p.yesno("pump_ask") then return end
      local a, b = p.var("vA") or 1, p.var("vB") or 0
      if a == 1 then p.say("pump_inlet"); return end
      if b == 0 then p.say("pump_drain"); return end
      p.say("pump_run")
      p.wait(1.4)
      p.setFlag("drained")
      p.say("pump_drained")
    end,
    -- P8 THE SQUAD CODE (cell 8): three digits, one from each of the ledgers of cells 3, 5 and 7
    code_lock = function(p)
      p.speaker(nil)
      if p.flag("code") then p.say("code_open"); return end
      p.say("code_look")
      if not (p.flag("c3") and p.flag("c5") and p.flag("c7")) then p.say("code_missing") end
      if not p.yesno("code_ask") then return end
      local right = true
      for i = 1, 3 do
        local k = p.choose("code_digit_" .. i, DIGITS)
        if k ~= digitIx(CODE[i]) then right = false end
      end
      if not right then
        p.say("code_wrong")
        p.speaker("rui"); p.say("rui_code")
        return
      end
      p.say("code_right")
      p.setFlag("code")
      p.wait(0.8)
      p.say("code_open")
    end,
    -- THE END: SABLE outside BRASK's pit on the mesa
    talk_sable_end = function(p)
      p.speaker("sable_end")
      if p.flag("done") then p.say("sable_end_after"); return end
      -- postgame2: THE END as a scene - the pit's mouth, the mesa east to the WATER BOARD pump house (E17), SABLE
      scene(p, "scene_end", {
        { eye = { 20, 90, 120 }, at = { 140, 20, 250 }, hold = 0.8 }, -- the WATER BOARD pump house east of the gate (E17)
        { eye = { -106, 32, 4 }, at = { -106, 14, -46 }, secs = 1.8, hold = 0.3 }, -- SABLE
      })
      p.speaker("sable_end"); p.say("sable_end")
      local n, names = p.pgMissing()
      if n > 0 then p.say("sable_end_left", { n = n, names = names }) end
      p.say("sable_leads")
      p.speaker("rui"); p.say("rui_leads")
      p.speaker("sable_end"); p.say("sable_reward")
      p.giveItem(68, 2) -- RARE CANDY x2
      p.setFlag("done"); p.setQuest("done")
      p.say("sable_last")
    end,
  },
}
