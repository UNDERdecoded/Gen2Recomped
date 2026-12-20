-- COLOSSEUM+ LEGENDS rounds 16-17: chapter E10 "Echoes of Orre" - its MAIN quest, the three eras (COLOSSEUM_PLUS.md 3.6;
-- 8 LQ15: "once purified Celebi carries Wes and Rui to the past"). Gate: LQ15 done + the CELEBI from it PURIFIED
-- (`lq15.purified`, set by legends/LegendField when the party holds it purified - LIGHT's public calls only).
-- THE TRIGGER (3.6): in the TIME GROVE (the GROVE'S HEART's dais), with RUI along and a LIGHT or RADIANT POKeMON in the party
-- (p.lightBest() >= 1: "a Light POKeMON's glow lets Celebi see the trainer"), CELEBI carries Wes and Rui away in a green flash.
-- ERA 1 THE GREEN AGE (plus:e10_valley, round 16): Orre before the desert - a river valley where Agate will stand, the
-- CARETAKERS' village; the river rose and drowned the old grove, and the great VENUSAUR who sheltered it closed its heart in
-- grief (a natural closing: no Cipher, no brand). ELDER ANWE's plan from the oldest song: a STONE that holds light, set
-- where a bright POKeMON's light is strongest. THE THREE RISES (round 16): only the north rise over the drowned grove makes
-- the lead's glow swell. ROUND 17: THE STONE - cut at the quarry under the east cliff (strike the pale seam: the wrong strike
-- only chips it), hauled on its sledge and raised on the north rise (scenes) - then THE FIRST PURIFICATION: the lead's light
-- poured into the stone, the VENUSAUR's lost little one (SQ58: KIO's request, found in the reeds) beside it, the great
-- VENUSAUR's heart opens (the Relic Stone's beginning). SQ60 (CELEBI's seeds) runs from here.
-- ERA 2 THE FOUNDING (plus:e10_ranch, round 17): CELEBI's flash slips FORWARD - sixty years ago, the oasis where PHENAC is
-- being built, a ranch, PYRITE's first shaft. ORVAL (ILKA's grandfather) cannot get PHENAC's FIRST PUMP to draw: three valves
-- on the pipe run, opened in the order on his chalk board (the far valve, the one by the bench, the one by the trough - a
-- wrong turn blows them all shut). SQ59: he asks Wes to leave his mark on the plate - the hourglass in a ring of leaves I2's
-- ILKA could never place. Era battles: ranch hand HANK, dig worker LUPE, mine boss GAGE (optional).
-- ERA 3 THE GLIMPSE AHEAD (plus:e10_ridge, round 17): the flash slips once more - a dark ridge at night, new lights on the
-- coast, a storm turning over the sea; nobody met, nothing touched, no person or event named; CELEBI pulls them back at once
-- ("not yet") -> the GROVE'S HEART a moment after they left. E10 DONE.
-- CUTSCENES (plus/scene/SceneCam): departure, arrival, drowned grove, the rise, the quarry, the raising, the purification,
-- the slip, the Founding's arrival, the pump, the ridge, the return.
local OFFER = { all = { { flag = "lq15.done" }, { flag = "lq15.purified" } } }
local RISES = { w = false, h = false, n = true }
local VALVES = { "b", "c", "a" }   -- the chalk board's order (the far valve, the one by the bench, the one by the trough)
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function lead(p)
  local t, name = 0, nil
  if p.lightLead then t = p.lightLead() or 0 end
  if p.lightLeadName then name = p.lightLeadName() end
  return t, name or "Your POKeMON"
end
local function rise(which)
  return function(p)
    p.speaker(nil)
    p.say("rise_look")
    local t, name = lead(p)
    if t < 1 then p.say("rise_nolight"); return end
    if not RISES[which] then p.say("rise_steady", { mon = name }); return end
    if p.flag("spot") then p.say("rise_found", { mon = name }); return end
    p.setFlag("spot")
    sound(p, 0x3CA)
    scene(p, nil, {
      { on = "rise_n", frame = "medium", from = 0, elev = 24, say = "rise_swells" },
      { on = { "rise_n", "captives:1" }, frame = "wide", from = 20, elev = 30, secs = 2.2 },
      { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_rise", who = "rui" },
    })
  end
end
local function valve(which)
  return function(p)
    p.speaker(nil)
    if p.flag("valve") then p.say("valve_open"); return end
    local seq = tostring(p.var("valves") or "")
    if seq:find(which, 1, true) then p.say("valve_already"); return end
    p.say("valve_turn_" .. which)
    seq = seq .. which
    local want = table.concat(VALVES):sub(1, #seq)
    if seq ~= want then
      sound(p, 0x44)
      p.say("valve_blow")
      p.setVar("valves", "")
      return
    end
    p.setVar("valves", seq)
    sound(p, 0x3B)
    if #seq < #VALVES then p.say("valve_more"); return end
    -- all three in order: the pump draws
    p.setFlag("valve")
    sound(p, 0x3CA)
    scene(p, nil, {
      { on = "rn_pump", frame = "medium", from = 0, elev = 18, say = "pump_cough", shake = 0.5 },
      { on = { "rn_pump", "rn_trough" }, frame = "wide", from = 25, elev = 24, secs = 1.8, say = "pump_flow" },
      { on = { "rn_pump", "rn_board" }, frame = "medium", from = -20, elev = 12, secs = 1.2, say = "orval_flow", who = "orval" },
      { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_pump", who = "rui" },
    })
  end
end
return {
  kind = "quest",
  id = "e10",
  title = "Echoes of Orre",
  type = "main",
  chapter = "E10",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:lq15_heart", x = 0, z = -100, label = "e10.where" },
  giver = "anwe",
  flags = { "went", "arrived", "asked", "seen_grove", "spot", "told", "cut", "stone", "purified", "slip", "ranch", "orval",
    "valve", "ridge", "seen_view", "done", "back" },
  speakers = {
    rui = { name = "rui_name" },
    anwe = { name = "anwe_name", npc = "e10_anwe" },
    orval = { name = "orval_name", npc = "e10_orval" },
    celebi = { name = "celebi_name" },
  },
  steps = {
    { id = "go", text = "step_go", flag = "went", where = { room = "plus:lq15_heart", x = 0, z = -100 } },
    { id = "anwe", text = "step_anwe", flag = "asked", where = { room = "plus:e10_valley", x = 110, z = -10 }, npc = "e10_anwe" },
    { id = "grove", text = "step_grove", flag = "seen_grove", where = { room = "plus:e10_valley", x = -100, z = -230 } },
    { id = "rise", text = "step_rise", flag = "spot", where = { room = "plus:e10_valley", x = 40, z = -210 } },
    { id = "told", text = "step_told", flag = "told", where = { room = "plus:e10_valley", x = 110, z = -10 }, npc = "e10_anwe" },
    { id = "cut", text = "step_cut", flag = "cut", where = { room = "plus:e10_valley", x = 222, z = -148 } },
    { id = "stone", text = "step_stone", flag = "stone", where = { room = "plus:e10_valley", x = 40, z = -220 } },
    { id = "purify", text = "step_purify", flag = "purified", where = { room = "plus:e10_valley", x = 40, z = -226 } },
    { id = "slip", text = "step_slip", flag = "slip", where = { room = "plus:e10_valley", x = 44, z = 194 } },
    { id = "valve", text = "step_valve", flag = "valve", where = { room = "plus:e10_ranch", x = 30, z = -50 }, npc = "e10_orval" },
    { id = "ahead", text = "step_ahead", flag = "ridge", where = { room = "plus:e10_ranch", x = 40, z = 160 } },
    { id = "home", text = "step_home", flag = "done", where = { room = "plus:e10_ridge", x = 0, z = -70 } },
  },
  scripts = {
    -- THE DEPARTURE (the GROVE'S HEART): CELEBI out of its ball over the dais; it needs a LIGHT POKeMON to see Wes
    depart = function(p, arg)
      if not (arg and arg.byA) then return end -- legends18: an A-object (uxHint light), never a walk-in when passing CELEBI
      p.speaker(nil)
      p.say("depart_look")
      if (p.lightBest and p.lightBest() or 0) < 1 then p.say("depart_dark"); return end
      -- REVISITS (3.6, legends18): after E10, once per day - CELEBI takes Wes to the GREEN AGE or the FOUNDING
      local room = "plus:e10_valley"
      if p.flag("done") then
        local today = p.today and p.today() or "?"
        if p.var("trip_day") == today then p.say("depart_tired"); return end
        local pick = p.ask("depart_which", { "era_green", "era_founding", "era_stay" })
        if pick == 3 or pick == nil then return end
        if pick == 2 then room = "plus:e10_ranch" end
        p.setVar("trip_day", today)
      else
        if not p.yesno("depart_ask") then return end
      end
      if not p.flag("went") then p.setFlag("went"); p.setQuest("active") end
      scene(p, nil, {
        { on = "e10_celebi_at", frame = "medium", from = 0, elev = 20, say = "depart_glow", shake = 0.6 },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_depart", who = "rui" },
        { on = "e10_celebi_at", frame = "close", from = 0, elev = 30, secs = 1.4, say = "depart_flash", shake = 1.2 },
      })
      sound(p, 0x3CA)
      p.fade("out", 0.6)
      p.warp(room, 1)
      p.fade("in", 0.8)
    end,
    -- THE ARRIVAL: the valley, the river, the village
    arrive = function(p)
      if p.flag("arrived") then return end
      p.setFlag("arrived")
      scene(p, "e10.seen_valley", {
        { on = "player", frame = "high", from = 0, elev = 36, dist = 260, say = "arrive_first" },
        { on = { "river_3", "river_6" }, frame = "wide", from = 30, elev = 26, secs = 2.2, say = "arrive_river" },
        { on = { "hut_1", "hut_2" }, frame = "wide", from = 0, elev = 24, secs = 2.0, say = "arrive_village" },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_arrive", who = "rui" },
      }, { title = "e10.scene_title" })
    end,
    talk_anwe = function(p)
      p.speaker("anwe")
      if not p.flag("asked") then
        p.say("anwe_first")
        p.say("anwe_plan")
        p.setFlag("asked")
        return
      end
      if p.flag("spot") and not p.flag("told") then
        p.say("anwe_found")
        p.setFlag("told")
        return
      end
      if p.flag("purified") then p.say("anwe_thanks"); return end
      if p.flag("stone") then p.say("anwe_stone"); return end
      if p.flag("told") then p.say("anwe_after"); return end
      p.say("anwe_wait")
    end,
    talk_kio = function(p)
      p.speaker(nil)
      if p.flag("purified") then p.say("kio_after"); return end
      p.say("kio_talk")
    end,
    -- THE DROWNED GROVE: the great VENUSAUR in its grief
    grove = function(p)
      if p.flag("seen_grove") then return end
      scene(p, "e10.seen_grove", {
        { on = "dg_trunk1", frame = "wide", from = 0, elev = 26, say = "grove_first" },
        { on = "captives:1", frame = "medium", from = 10, elev = 18, secs = 1.8, say = "grove_venusaur" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_grove", who = "rui" },
      })
      p.setFlag("seen_grove")
    end,
    venusaur = function(p)
      p.speaker(nil)
      if p.flag("purified") then p.say("venusaur_open"); return end
      p.say("venusaur_look")
    end,
    rise_w = rise("w"), rise_h = rise("h"), rise_n = rise("n"),
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    -- THE QUARRY under the east cliff: strike the pale seam (the lead POKeMON), the block comes away whole
    quarry = function(p)
      p.speaker(nil)
      if p.flag("cut") then p.say("quarry_done"); return end
      if not p.flag("told") then p.say("quarry_early"); return end
      p.say("quarry_look")
      local _, name = lead(p)
      local pick = p.ask("quarry_where", { "quarry_seam", "quarry_face", "quarry_foot" }, { mon = name })
      if pick ~= 1 then
        sound(p, 0x44)
        p.say(pick == 2 and "quarry_chip_face" or "quarry_chip_foot", { mon = name })
        return
      end
      p.setFlag("cut")
      sound(p, 0x3CA)
      scene(p, nil, {
        { on = "q_face", frame = "medium", from = -10, elev = 16, say = "quarry_strike", shake = 1.0 },
        { on = { "q_face", "player" }, frame = "wide", from = 20, elev = 22, secs = 1.6, say = "quarry_free", shake = 0.6 },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_quarry", who = "rui" },
      })
      -- THE HAUL and THE RAISING on the north rise
      p.say("haul_go")
      p.fade("out", 0.5)
      p.setFlag("stone")
      p.wait(0.6)
      p.fade("in", 0.6)
      scene(p, nil, {
        { on = "stone_n", frame = "wide", from = 0, elev = 30, secs = 2.0, say = "raise_ropes" },
        { on = "stone_n", frame = "medium", from = 15, elev = 18, secs = 1.6, say = "raise_up", shake = 0.8 },
        { on = { "stone_n", "captives:1" }, frame = "wide", from = -20, elev = 34, secs = 2.0, say = "raise_stands" },
      }, { title = "e10.scene_stone" })
    end,
    -- THE FIRST PURIFICATION at the new stone: the lead's light into the stone, the little one, the great heart opens
    ritual = function(p)
      p.speaker(nil)
      if p.flag("purified") then p.say("stone_after"); return end
      if not p.flag("stone") then return end
      p.say("stone_look")
      local t, name = lead(p)
      if t < 1 then p.say("stone_nolight"); return end
      if not p.flag("sq58.found") then p.say("stone_wait_little"); return end
      if not p.yesno("stone_ask", { mon = name }) then return end
      sound(p, 0x3CA)
      scene(p, nil, {
        { on = "stone_n", frame = "medium", from = 0, elev = 20, say = "pure_pour", shake = 0.4 },
        { on = { "stone_n", "captives:1" }, frame = "wide", from = 20, elev = 36, secs = 2.2, say = "pure_beam" },
        { on = "captives:1", frame = "medium", from = 10, elev = 16, secs = 1.8, say = "pure_little" },
        { on = "captives:1", frame = "close", from = 0, elev = 14, secs = 1.8, say = "pure_open", shake = 0.6 },
      }, { title = "e10.scene_pure" })
      if t >= 2 then p.say("pure_radiant", { mon = name }) end
      p.setFlag("purified")
      if p.lightAward then pcall(p.lightAward, 800, "e10 first purification") end
      scene(p, nil, {
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_pure", who = "rui" },
        { on = "e10_anwe", frame = "medium", from = 0, elev = 12, secs = 1.2, say = "anwe_pure", who = "anwe" },
      })
      p.speaker(nil)
      p.say("pure_relic")
    end,
    -- CELEBI's glade: home (round 16), or - once the first purification is done - the flash slips FORWARD (the Founding)
    go_home = function(p, arg)
      if not (arg and arg.byA) then return end -- legends18: an A-object (uxHint light), never a walk-in when passing CELEBI
      p.speaker(nil)
      p.say("glade_celebi")
      if p.flag("purified") and not p.flag("slip") then
        if not p.yesno("slip_ask") then return end
        p.setFlag("slip")
        scene(p, nil, {
          { on = "e10_home", frame = "medium", from = 0, elev = 22, say = "slip_flash", shake = 1.0 },
          { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_slip", who = "rui" },
        })
        sound(p, 0x3CA)
        p.fade("out", 0.6)
        p.warp("plus:e10_ranch", 1)
        p.fade("in", 0.8)
        return
      end
      if not p.yesno("return_ask") then return end
      p.say("return_flash")
      p.fade("out", 0.6)
      p.warp("plus:lq15_heart", 1)
      p.fade("in", 0.8)
      p.setFlag("back")
      p.say("return_back")
    end,
    -- ERA 2 THE FOUNDING
    ranch_arrive = function(p)
      if p.flag("ranch") then return end
      p.setFlag("ranch")
      scene(p, "e10.seen_ranch", {
        { on = "player", frame = "high", from = 0, elev = 36, dist = 260, say = "ranch_first" },
        { on = { "oasis", "rn_pump" }, frame = "wide", from = 20, elev = 26, secs = 2.2, say = "ranch_oasis" },
        { on = { "dig_scaf1", "dig_wall2" }, frame = "wide", from = -20, elev = 24, secs = 2.0, say = "ranch_dig" },
        { on = { "rn_wind", "captives:1" }, frame = "wide", from = 10, elev = 24, secs = 2.0, say = "ranch_ranch" },
        { on = "mine_frame", frame = "wide", from = 0, elev = 28, secs = 1.8, say = "ranch_mine" },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_ranch", who = "rui" },
      }, { title = "e10.scene_founding" })
    end,
    talk_orval = function(p)
      p.speaker("orval")
      if p.flag("valve") then
        if p.flag("sq59.done") then p.say("orval_after"); return end
        p.say("orval_thanks"); return
      end
      if not p.flag("orval") then
        p.say("orval_first")
        p.setFlag("orval")
        return
      end
      p.say("orval_wait")
    end,
    talk_dessa = function(p)
      p.speaker(nil)
      if p.flag("valve") then p.say("dessa_after"); return end
      p.say("dessa_talk")
    end,
    board = function(p) p.speaker(nil); p.say("board_read") end,
    valve_a = valve("a"), valve_b = valve("b"), valve_c = valve("c"),
    ranch_aid = function(p)
      p.speaker(nil)
      p.say("ranch_aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    -- CELEBI at the ranch: on (the glimpse ahead) once the pump draws
    ranch_go = function(p, arg)
      if not (arg and arg.byA) then return end -- legends18: an A-object (uxHint light), never a walk-in when passing CELEBI
      p.speaker(nil)
      p.say("ranch_celebi")
      if not p.flag("valve") then p.say("ranch_celebi_wait"); return end
      if p.flag("done") then -- a revisit: straight home (the glimpse ahead happens once)
        if not p.yesno("return_ask") then return end
        p.say("return_flash")
        p.fade("out", 0.6)
        p.warp("plus:lq15_heart", 1)
        p.fade("in", 0.8)
        return
      end
      if not p.yesno("ranch_go_ask") then return end
      scene(p, nil, {
        { on = "e10_ranch_go", frame = "medium", from = 0, elev = 22, say = "slip_again", shake = 1.2 },
      })
      sound(p, 0x3CA)
      p.fade("out", 0.6)
      p.warp("plus:e10_ridge", 1)
      p.fade("in", 1.0)
    end,
    -- ERA 3 THE GLIMPSE AHEAD: the ridge (arrival), the view from its edge, CELEBI pulls them back
    ridge = function(p)
      if p.flag("ridge") then return end
      p.setFlag("ridge")
      scene(p, nil, {
        { on = "player", frame = "high", from = 0, elev = 30, dist = 200, say = "ridge_first" },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_ridge", who = "rui" },
      }, { title = "e10.scene_ridge" })
    end,
    ridge_look = function(p)
      if p.flag("done") then return end
      if not p.flag("seen_view") then
        p.setFlag("seen_view")
        scene(p, nil, {
          { on = "rg_coast", frame = "wide", from = 0, elev = 10, secs = 2.6, say = "ridge_lights" },
          { on = "rg_storm", frame = "wide", from = 0, elev = 14, secs = 2.6, say = "ridge_storm", shake = 0.5 },
          { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_view", who = "rui" },
        })
        sound(p, 0x44)
      end
      p.speaker("celebi")
      p.say("celebi_not_yet")
      p.speaker(nil)
      p.fade("out", 0.4)
      p.warp("plus:lq15_heart", 1)
      p.fade("in", 0.8)
      -- THE RETURN: the GROVE'S HEART a moment after they left; CELEBI's bond
      scene(p, nil, {
        { on = "e10_celebi_at", frame = "medium", from = 0, elev = 22, secs = 1.6, say = "return_heart" },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_home", who = "rui" },
        { on = "e10_celebi_at", frame = "close", from = 0, elev = 26, secs = 1.4, say = "celebi_bond" },
      }, { title = "e10.scene_return" })
      p.setFlag("back")
      p.setFlag("done")
      p.setQuest("done")
      p.giveItem(68, 2) -- RARE CANDY x2
      if p.lightAward then pcall(p.lightAward, 1000, "e10 echoes") end
      p.say("e10_end")
    end,
  },
}
