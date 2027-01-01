-- COLOSSEUM+ FOS1 (user 2026-12-30: "In the sandstorm area add a sand tower with fossils in it that can be turned back into real pokemon at
-- a laboratory", "many floors enemies", "able to be revived pre post game after pyrite town"): side quest "Deep Time".
-- THE COILSTONE TOWER stands on R1 in the haze at the SABLE DEEP storm's edge (no DUST GOGGLES needed), seven floors, seven
-- fossils at the crown: he takes TWO, then the tower falls to a ruin; after the credits the wind bares two more in it. DR. SEDGE's laboratory by the road revives them.
-- Gate for both doors: Pyrite's Colosseum won (disc flag 1033). DR. FENWICK's reviver at the cups (e12) keeps its own four fossils.
local OPEN = { discFlag = 1033 }
local SHUT = { discFlag = 1033, is = false }
local ORDER = { "claw", "helix", "dome", "root", "amber", "horn", "shell" }
local FALLEN, STANDS = { flag = "fos1.fallen" }, { flag = "fos1.fallen", is = false }
local ROAD, DOOR = "plus:road_r1", 18 -- the tower's own way back on R1 (legends/LegendEntries, key desert:to_st_f1; tests/colosseum_fos1 checks it)
local function took(p, k)
  p.setFlag("fos_" .. k)
  p.speaker(nil); p.say("fos_" .. k)
end
-- at the crown: two of the seven, then the tower comes down
local function pick(p, k)
  if p.flag("fos_" .. k) or p.flag("fallen") then return end
  p.speaker(nil)
  if not p.yesno("ask_" .. k) then return end
  took(p, k)
  if not p.flag("one") then p.setFlag("one"); p.say("one_more"); return end
  p.lock()
  if p.sceneShake then p.sceneShake(1.4, 1.2) end
  p.wait(1.0); p.say("rumble")
  if p.sceneShake then p.sceneShake(3.0, 1.6) end
  p.wait(0.8); p.say("run")
  p.setFlag("fallen")
  if p.towerHold then p.towerHold() end
  p.unlock()
  p.warp(ROAD, DOOR)
  p.lock(); p.wait(0.4)
  if p.towerFall then p.towerFall() end
  p.unlock()
  p.speaker(nil); p.say("after_fall"); p.say("fos_hint")
end
-- after the credits: the wind has laid two more bare in the ruin (any of the five he left)
local function ruin(p, n)
  if p.flag("ruin" .. n) then return end
  local left, opts = {}, {}
  for _, k in ipairs(ORDER) do if not p.flag("fos_" .. k) then left[#left + 1] = k; opts[#opts + 1] = "opt_" .. k end end
  if #left == 0 then return end
  opts[#opts + 1] = "opt_cancel"
  p.speaker(nil); p.say("ruin_find")
  local k = left[p.ask("ruin_which", opts) or 0]
  if not k then return end
  p.setFlag("ruin" .. n); took(p, k); p.say("fos_hint")
end
return {
  kind = "quest",
  id = "fos1",
  title = "Deep Time",
  type = "side",
  chapter = "I3",
  offer = OPEN,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r1", x = -470, z = 11600, label = "fos1.where" },
  giver = "sedge",
  flags = { "asked", "trial1", "sun", "trial5", "trial6", "beat_quarry", "done", "one", "fallen", "ruin1", "ruin2", "crown_seen", "fos_claw", "fos_helix", "fos_dome", "fos_root", "fos_amber", "fos_horn", "fos_shell", "rev_claw", "rev_helix", "rev_dome", "rev_root", "rev_amber", "rev_horn", "rev_shell" },
  speakers = { sedge = { name = "sedge_name", npc = "fl_sedge" }, aide = { name = "aide_name", npc = "fl_aide" }, quarry = { name = "quarry_name", npc = "st_quarry" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:fossil_lab" } },
    { id = "top", text = "step_top", flag = "fallen", where = { room = "plus:road_r1", x = 1510, z = 11600 } },
    { id = "wake", text = "step_wake", flag = "done", where = { room = "plus:fossil_lab" } },
  },
  -- the two buildings on R1 (plus/desert/DesertLink's adds)
  adds = {
    {
      id = "fos1", road = "plus:road_r1",
      flats = { { id = "coilstone", x = 1700, z = 11600, r = 190, ramp = 260, clear = 160, y = 84, road = false }, { id = "deep_time_lab", x = -350, z = 11600, r = 150, ramp = 200, clear = 230, y = 86, road = false } },
      doors = {
        { id = "to_st_f1", x = 1566, z = 11600, r = 15, when = { all = { OPEN, STANDS } }, to = { room = "plus:st_f1", entry = 1 }, back = { 1528, 11600, 270 }, backFor = { room = "plus:st_f1", door = "st_out" } },
        { id = "to_fossil_lab", x = -434, z = 11600, r = 13, when = OPEN, to = { room = "plus:fossil_lab", entry = 1 }, back = { -472, 11600, 270 }, backFor = { room = "plus:fossil_lab", door = "fl_out" } },
      },
      triggers = {
        { id = "st_shut", x = 1550, y = 84, z = 11600, w = 30, d = 40, h = 200, script = "fos1.tower_shut", when = SHUT },
        { id = "st_dig_r1", x = 1552, y = 84, z = 11492, w = 46, d = 40, h = 200, script = "fos1.ruin_1", when = { all = { { credits = true }, FALLEN, { flag = "fos1.ruin1", is = false } } }, uxHint = "clue" },
        { id = "st_dig_r2", x = 1548, y = 84, z = 11712, w = 46, d = 40, h = 200, script = "fos1.ruin_2", when = { all = { { credits = true }, FALLEN, { flag = "fos1.ruin2", is = false } } }, uxHint = "clue" },
        { id = "st_ruin_look", x = 1574, y = 84, z = 11600, w = 22, d = 34, h = 200, script = "fos1.ruin_look", when = FALLEN },
        { id = "fl_shut", x = -450, y = 86, z = 11600, w = 26, d = 30, h = 200, script = "fos1.lab_shut", when = SHUT },
      },
      decor = {
        { "fossil1.sand_tower", 1700, 11600, 270, 1, when = STANDS, far = 9000 }, { "fossil1.sand_ruin", 1700, 11600, 270, 1, when = FALLEN, far = 5000, solid = false },
        { "fossil1.fossil_shell", 1576, 11492, 270, 1.2, solid = false, when = { all = { { credits = true }, FALLEN, { flag = "fos1.ruin1", is = false } } } }, { "fossil1.fossil_ribs", 1572, 11712, 270, 1.0, solid = false, when = { all = { { credits = true }, FALLEN, { flag = "fos1.ruin2", is = false } } } }, { "fossil1.fossil_lab", -350, 11600, 270, 1 },
        { "fossil1.fossil_ribs", 1510, 11480, 250, 1.8 }, { "fossil1.fossil_shell", 1520, 11710, 290, 1.7 }, { "original3.ruin_column", 1530, 11544, 0, 1.6 }, { "original3.ruin_column", 1530, 11656, 0, 1.2 },
        { "lights.barrel_lantern", 1550, 11560, 0, 1.2 }, { "lights.barrel_lantern", 1550, 11640, 0, 1.2 },
        { "original3.village_sign", -490, 11550, 270, 1.3 }, { "phenac.palm_planter", -462, 11566, 0, 0.9 }, { "phenac.palm_planter", -462, 11634, 0, 0.9 }, { "phenac.palm", -440, 11700, 0, 1.2 },
      },
    },
  },
  scripts = {
    pick_claw = function(p) pick(p, "claw") end,
    pick_helix = function(p) pick(p, "helix") end,
    pick_dome = function(p) pick(p, "dome") end,
    pick_root = function(p) pick(p, "root") end,
    pick_amber = function(p) pick(p, "amber") end,
    pick_horn = function(p) pick(p, "horn") end,
    pick_shell = function(p) pick(p, "shell") end,
    ruin_1 = function(p) ruin(p, 1) end,
    ruin_2 = function(p) ruin(p, 2) end,
    ruin_look = function(p) p.speaker(nil); p.say("ruin_look") end,
    crown = function(p) if p.flag("crown_seen") then return end; p.setFlag("crown_seen"); p.speaker("quarry"); p.say("quarry_see") end,
    tower_shut = function(p) p.speaker(nil); p.say("tower_shut") end,
    lab_shut = function(p) p.speaker(nil); p.say("lab_shut") end,
    tablet1 = function(p) p.speaker(nil); p.say("tablet1") end,
    tablet3 = function(p) p.speaker(nil); p.say("tablet3") end,
    tablet5 = function(p) p.speaker(nil); p.say("tablet5") end,
    tablet6 = function(p) p.speaker(nil); p.say("tablet6") end,
    look_reviver = function(p) p.speaker(nil); p.say("reviver_look") end,
    talk_aide = function(p) p.speaker("aide"); p.say(p.flag("done") and "aide_after" or "aide_line") end,
    talk_quarry = function(p)
      if p.flag("beat_quarry") then return end
      p.speaker("quarry"); p.say("quarry_intro")
      if p.trainer("quarry") ~= "won" then return end
      p.speaker("quarry"); p.say("quarry_leave")
      p.setFlag("beat_quarry")
      if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
    end,
    talk_sedge = function(p)
      p.speaker("sedge")
      if not p.flag("asked") then p.say("sedge_ask"); p.setFlag("asked"); p.setQuest("active") end
      local held, left = {}, 0
      for _, k in ipairs(ORDER) do if not p.flag("rev_" .. k) then left = left + 1; if p.flag("fos_" .. k) then held[#held + 1] = k end end end
      if #held == 0 then p.say(p.flag("ruin1") and p.flag("ruin2") and "sedge_all" or p.flag("fallen") and "sedge_fallen" or "sedge_none"); return end
      local opts = {}
      for i, k in ipairs(held) do opts[i] = "opt_" .. k end
      opts[#opts + 1] = "opt_cancel"
      local k = held[p.ask("sedge_which", opts) or 0]
      if not k then p.say("sedge_cancel"); return end
      p.say("sedge_go")
      local got
      if k == "claw" then got = p.givePokemon(390, 20)
      elseif k == "helix" then got = p.givePokemon(138, 20)
      elseif k == "dome" then got = p.givePokemon(140, 20)
      elseif k == "root" then got = p.givePokemon(388, 20)
      elseif k == "amber" then got = p.givePokemon(142, 20)
      elseif k == "horn" then got = p.givePokemon(246, 20)
      elseif k == "shell" then got = p.givePokemon(131, 20)
      end
      if not got then p.say("sedge_full"); return end
      p.setFlag("rev_" .. k)
      p.say("woke_" .. k) -- play1: which POKeMON it is (nothing named it before)
      p.say(got == "pc" and "sedge_pc" or "sedge_done")
      if p.flag("fallen") and not p.flag("done") then p.say("sedge_thanks"); p.giveItem(110, 1); p.setFlag("done"); p.setQuest("done") end
    end,
  },
}
