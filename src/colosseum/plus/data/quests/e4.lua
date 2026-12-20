-- COLOSSEUM+ POSTGAME round 3: chapter E4 "The Dry Season" - its MAIN quest (COLOSSEUM_PLUS.md 3.5 E4, 9 #13, 26).
-- Gate: the credits + E2 done (SABLE's last lead on the mesa: "the wells"). SABLE's mail: the town wells are failing.
-- The story: the wells of PHENAC, PYRITE and AGATE are going dry. At each one Wes finds the same thing - a new pipe sunk
-- beside the old shaft, stamped KESSIT DRILLING with a LINE letter and a DRAW number, its stone warm to the touch - all
-- of them running east. The three lines meet on the SUNSCAR CALDERA above CINDERSTEP (the EMBER STATION's survey trail,
-- closed "by order of KESSIT DRILLING"). Wes climbs the RIM TRAIL (steam vents, a STRENGTH cap), crosses the caldera's
-- ASH FLATS (a lava flow crossed on cooling crust lobes) and reaches KESSIT's DRAIN HEAD: a derrick over the caldera's
-- throat, pumping the towns' water down into the volcano. He beats the DRILL BOSS, douses the flare across the gangway
-- (WATER) and shuts the three lines in the right order (the deepest draw first - the DRAW numbers the wells gave him):
-- the pump stops. The lines go on DOWN the throat - toward CINDERSTEP's inner volcano, where the EMBER STATION's
-- geologist HALE went down this morning. Meeting HALE there ends E4 and opens LQ04's key quest (lq04k "The Furnace Key",
-- GROUDON round 1: same gate, credits + e2.done - E4 only leads into it, and sets `e4.done`, which LightData reads for
-- the Relic Stone ritual). A player who already went down (lq04k asked / LQ04 done) closes E4 at the drain head.
-- Rooms: the three town wells (overlays M1_out_e4 / M2_out_e4 / M3_out_e4), CINDERSTEP's trailhead (plus/umbral/E4Link),
--   plus:e4_rim   THE RIM TRAIL (from CINDERSTEP's T3) - three tiers up the caldera's outer flank
--   plus:e4_flats THE ASH FLATS - the caldera floor, a lava flow, the crust lobes
--   plus:e4_head  THE DRAIN HEAD - KESSIT DRILLING's derrick over the throat
-- Puzzles (pad / keyboard / touch = walking + A / YES / NO; never a soft-lock): P1 the VENT ROW (three steam vents on
-- their own beats across the rim's middle tier), P2 the STRENGTH CAP (a vent that never rests: push the boulder onto it),
-- P3 the CRUST LOBES (a wave of cooling crust across the flow; a lobe melting under Wes sets him back, 6 % HP, never a
-- faint), P4 the FLARE (WATER, TypePuzzle fire_wall; the RANGERS' loan), P5 THE LINES (shut A / B / C by their DRAW,
-- deepest first; a wrong valve hammers the line and every valve opens again - the board says the rule).
local OFFER = { all = { { credits = true }, { flag = "e2.done" } } }
local function scene(p, flag, shots)
  if not (p.sceneCam and p.lock) then return false end -- (an api without the scene tools: the beat's lines only)
  if flag then
    if p.flag(flag) then return false end
    p.setFlag(flag)
  end
  p.lock(); p.wait(0.2); p.sceneBars(true)
  for i, s in ipairs(shots) do
    p.sceneCam({ eye = s.eye, at = s.at, on = s.on, frame = s.frame, from = s.from, elev = s.elev, dist = s.dist, secs = (i == 1) and 0 or (s.secs or 1.6) }) -- (a shot may name its subject: plus/scene/SceneCam)
    p.wait(((i == 1) and 0 or (s.secs or 1.6)) + (s.hold or 0.5))
    if s.alert then p.alert(s.alert); p.wait(0.7) end
    if s.shake and p.sceneShake then p.sceneShake(s.shake, 0.6); p.wait(0.6) end
    if s.say then p.speaker(s.who); p.say(s.say) end
    for _, ln in ipairs(s.lines or {}) do p.speaker(ln[1]); p.say(ln[2]) end
  end
  p.sceneEnd(0.8); p.wait(0.9); p.sceneBars(false); p.unlock()
  return true
end
local function linesOnly(p, list) for _, ln in ipairs(list) do p.speaker(ln[1]); p.say(ln[2]) end end

-- the town wells: { flag, line key, the well's own shot (eye, at: the disc room's world units) }
local WELLS = {
  phenac = { flag = "w_phenac", keeper = "ossa", shot = { on = { "e4_ossa", "e4_well_collar_phenac" }, frame = "two", from = 25 } },
  pyrite = { flag = "w_pyrite", keeper = "gret", shot = { on = { "e4_gret", "e4_well_collar_pyrite" }, frame = "two", from = 25 } },
  agate = { flag = "w_agate", keeper = "eldra", shot = { on = { "e4_eldra", "e4_well_collar_agate" }, frame = "two", from = 25 } },
}
local function wellCount(p) local n = 0; for _, w in pairs(WELLS) do if p.flag(w.flag) then n = n + 1 end end; return n end
local function well(town)
  local W = WELLS[town]
  return function(p)
    p.speaker(W.keeper)
    if p.flag(W.flag) then p.say(W.keeper .. "_again"); return end
    if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
    p.say(W.keeper .. "_1")
    local shown = scene(p, nil, { { on = W.shot.on, frame = W.shot.frame, from = W.shot.from, hold = 0.6, say = "well_" .. town } })
    if not shown then p.speaker(nil); p.say("well_" .. town) end
    p.speaker(W.keeper); p.say(W.keeper .. "_2")
    p.setFlag(W.flag)
    local n = wellCount(p)
    p.speaker(nil)
    if n < 3 then p.say("wells_count", { n = n }); return end
    p.setFlag("wells")
    p.say("wells_all")
    p.speaker("rui"); p.say("rui_wells")
  end
end

-- P5 THE LINES: draw A 3 (PHENAC), B 1 (PYRITE), C 2 (AGATE): shut the deepest draw first -> A, C, B
local DRAW = { A = 3, B = 1, C = 2 }
local TOWN = { A = "PHENAC", B = "PYRITE", C = "AGATE" }
local function lineOrder(p) return p.var("order") or "" end
-- the pump stops (the third valve; `look` = a look run's replay: the scene only)
local function pumpStops(p, look)
  p.speaker(nil)
  local SH = {
    { eye = { 40, 70, 40 }, at = { 0, 40, -110 }, hold = 0.3, shake = 0.5, say = "pump_1" },     -- the derrick's head
    { eye = { 0, 150, -20 }, at = { 0, -10, -200 }, secs = 2.2, hold = 0.4, say = "pump_2" },    -- down the throat
    { eye = { 30, 60, 0 }, at = { 0, 12, -60 }, secs = 1.6, hold = 0.2, lines = { { "rui", "rui_pump" }, { "radio", "radio_1" }, { "radio", "radio_2" } } },
  }
  if not scene(p, nil, SH) then linesOnly(p, { { nil, "pump_1" }, { nil, "pump_2" }, { "rui", "rui_pump" }, { "radio", "radio_1" }, { "radio", "radio_2" } }) end
  if look then return end
  p.giveItem(110, 1) -- NUGGET (the drill crew's strongbox)
  -- a save already below (LQ04's key quest under way or done): HALE is met; E4 closes here
  if p.flag("lq04k.asked") or p.flag("lq04.done") then
    p.speaker(nil); p.say("end_already")
    p.giveItem(19, 2) -- FULL RESTORE x2
    p.setFlag("done"); p.setQuest("done")
  end
end
local function valve(L)
  return function(p)
    p.speaker(nil)
    if p.flag("drained") then p.say("valve_after", { town = TOWN[L] }); return end
    local order = lineOrder(p)
    if order:find(L, 1, true) then p.say("valve_shut", { line = L, town = TOWN[L] }); return end
    p.say("valve_look", { line = L, town = TOWN[L], draw = DRAW[L] })
    if not p.flag("beat_carran") then p.say("valve_watched"); return end
    if not p.flag("flare") then p.say("valve_flare"); return end
    if not p.yesno("valve_ask", { line = L }) then return end
    -- the deepest draw still open must go first
    local deepest, dd = nil, -1
    for k, d in pairs(DRAW) do if not order:find(k, 1, true) and d > dd then deepest, dd = k, d end end
    if L ~= deepest then
      p.setVar("order", "")
      if p.sceneShake then p.sceneShake(0.5, 0.7) end
      p.say("valve_hammer", { line = L })
      p.setVar("hammers", (p.var("hammers") or 0) + 1)
      return
    end
    order = order .. L
    p.setVar("order", order)
    p.say("valve_closed", { line = L, town = TOWN[L], n = #order })
    if #order < 3 then return end
    p.setFlag("drained")
    pumpStops(p)
  end
end

return {
  kind = "quest",
  id = "e4",
  title = "The Dry Season",
  type = "main",
  chapter = "E4",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M1_out", x = -120, z = -40, label = "e4.where" },
  giver = "sable",
  flags = { "asked", "w_phenac", "w_pyrite", "w_agate", "wells", "trail", "seen_rim", "rim_vista", "capped", "seen_flats",
    "crossed", "seen_head", "beat_carran", "flare", "drained", "hale_told", "done", "odell_met", "cap_seen" },
  speakers = {
    rui = { name = "rui_name" },
    sable = { name = "sable_name" },
    ossa = { name = "ossa_name", npc = "e4_ossa" },
    gret = { name = "gret_name", npc = "e4_gret" },
    eldra = { name = "eldra_name", npc = "e4_eldra" },
    odell = { name = "odell_name", npc = "e4_odell" },
    carran = { name = "carran_name", npc = "e4_carran" },
    radio = { name = "radio_name" },
    hale = { name = "hale_name", npc = "lq04_hale" },
  },
  mails = {
    { id = "wells", from = "sable_name", subject = "mail_subject", body = "mail_body", when = OFFER },
  },
  steps = {
    { id = "wells", text = "step_wells", flag = "wells", where = { room = "M1_out", x = -120, z = -40 } },
    { id = "trail", text = "step_trail", flag = "seen_rim", where = { room = "plus:cinderstep", x = 40, z = -470 } },
    { id = "rim", text = "step_rim", flag = "seen_flats", where = { room = "plus:e4_rim", x = -120, z = -300 } },
    { id = "flats", text = "step_flats", flag = "seen_head", where = { room = "plus:e4_flats", x = 0, z = -300 } },
    { id = "carran", text = "step_carran", flag = "beat_carran", where = { room = "plus:e4_head", x = 0, z = 60 } },
    { id = "lines", text = "step_lines", flag = "drained", where = { room = "plus:e4_head", x = 0, z = -70 } },
    { id = "hale", text = "step_hale", flag = "done", where = { room = "plus:cinder_core", x = 22, z = -176 } },
  },
  typePuzzles = {
    { id = "e4p4", wired = true, obstacle = "e4_flare", type = "WATER", room = "plus:e4_head", at = "the derrick's flare across the gangway",
      what = "a WATER-type POKeMON douses the flare", alt = "no WATER type: the ORRE RANGERS' loan POKeMON" },
  },
  scripts = {
    -- the town wells (any order)
    well_phenac = well("phenac"),
    well_pyrite = well("pyrite"),
    well_agate = well("agate"),
    -- CINDERSTEP's trailhead
    trail_closed = function(p)
      p.speaker(nil)
      if p.flag("wells") then return end
      p.say(p.flag("asked") and "trail_rope" or "trail_rope_idle")
    end,
    -- THE RIM TRAIL
    rim_in = function(p)
      if p.flag("seen_rim") then return end
      p.setFlag("seen_rim"); p.setFlag("trail")
      local shown = scene(p, nil, {
        { eye = { 0, 130, 330 }, at = { 0, 30, 40 }, hold = 0.5 },
        { eye = { 40, 150, 120 }, at = { 20, 50, -240 }, secs = 2.2, hold = 0.3, say = "rim_in" },
        { eye = { 60, 60, 250 }, at = { 90, 10, 190 }, secs = 1.6, hold = 0.2, lines = { { "odell", "odell_wave" } } },
      })
      if not shown then linesOnly(p, { { nil, "rim_in" }, { "odell", "odell_wave" } }) end
    end,
    talk_odell = function(p)
      p.speaker("odell")
      if not p.flag("odell_met") then p.setFlag("odell_met"); p.say("odell_1"); p.say("odell_2") else p.say("odell_again") end
      if p.yesno("odell_rest_ask") then p.heal(); p.speaker(nil); p.say("odell_rested") end
    end,
    vent_sign = function(p) p.speaker(nil); p.say(p.flag("capped") and "vent_sign_capped" or "vent_sign") end,
    capped = function(p)
      if p.flag("cap_seen") then return end
      p.setFlag("cap_seen"); p.speaker(nil); p.say("capped_line")
    end,
    rim_vista = function(p)
      if p.flag("rim_vista") then return end
      p.setFlag("rim_vista")
      local shown = scene(p, nil, {
        { eye = { -40, 110, -150 }, at = { -100, 60, -300 }, hold = 0.4 },
        { eye = { -100, 130, -190 }, at = { -116, 60, -314 }, secs = 2.0, hold = 0.5, say = "vista_1" }, -- (the notch: the to_flats door, the caldera beyond it)
        { eye = { -90, 90, -210 }, at = { -120, 60, -300 }, secs = 1.4, hold = 0.2, lines = { { "rui", "rui_vista" } } },
      })
      if not shown then linesOnly(p, { { nil, "vista_1" }, { "rui", "rui_vista" } }) end
    end,
    -- THE ASH FLATS
    flats_in = function(p)
      if p.flag("seen_flats") then return end
      p.setFlag("seen_flats")
      local shown = scene(p, nil, {
        { eye = { 0, 120, 340 }, at = { 0, 10, 160 }, hold = 0.5 },
        { eye = { -60, 110, 220 }, at = { -40, 0, 60 }, secs = 2.0, hold = 0.3, say = "flats_in" },
        { eye = { 0, 160, 120 }, at = { 0, 40, -300 }, secs = 2.0, hold = 0.3, say = "flats_derrick" },
      })
      if not shown then linesOnly(p, { { nil, "flats_in" }, { nil, "flats_derrick" } }) end
    end,
    flow_sign = function(p) p.speaker(nil); p.say("flow_sign") end,
    crossed = function(p)
      if p.flag("crossed") then return end
      p.setFlag("crossed"); p.speaker("rui"); p.say("rui_crossed")
    end,
    -- THE DRAIN HEAD
    head_in = function(p)
      if p.flag("seen_head") then return end
      p.setFlag("seen_head")
      local shown = scene(p, nil, {
        { eye = { 0, 90, 300 }, at = { 0, 20, 120 }, hold = 0.4 },
        { eye = { 60, 120, 120 }, at = { 0, 40, -120 }, secs = 2.0, hold = 0.3, say = "head_in" },
        { eye = { -150, 60, 40 }, at = { -220, 10, -40 }, secs = 1.8, hold = 0.3, say = "head_lines" },
        { eye = { 0, 40, 110 }, at = { 0, 14, 64 }, secs = 1.6, hold = 0.3, alert = "e4_carran" },
      })
      if not shown then linesOnly(p, { { nil, "head_in" }, { nil, "head_lines" } }) end
    end,
    talk_carran = function(p)
      p.speaker("carran")
      if p.flag("beat_carran") then p.say(p.flag("drained") and "carran_gone" or "carran_wait"); return end
      p.say("carran_intro")
      local r = p.trainer("carran")
      if r ~= "won" then return end
      p.setFlag("beat_carran")
      p.speaker("carran"); p.say("carran_beaten")
      p.speaker("rui"); p.say("rui_carran")
    end,
    -- the drill crew's water barrels (the drain head's rest)
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    board = function(p)
      p.speaker(nil)
      if p.flag("drained") then p.say("board_after"); return end
      p.say("board_1"); p.say("board_2", { order = lineOrder(p) ~= "" and lineOrder(p) or "-" })
    end,
    valve_a = valve("A"),
    valve_b = valve("B"),
    valve_c = valve("C"),
    reset = function(p)
      p.speaker(nil)
      if p.flag("drained") then p.say("valve_after", { town = "ALL" }); return end
      p.say("reset_look")
      if not p.yesno("reset_ask") then return end
      p.setVar("order", ""); p.say("reset_done")
    end,
    -- (look runs: the pump scene again)
    pump_stops = function(p) pumpStops(p, true) end,
    -- the INNER VOLCANO: HALE (walking up to him; his own talk then offers LQ04's key quest)
    hale = function(p)
      if p.flag("done") or not p.flag("drained") then return end
      p.lock()
      p.speaker("hale"); p.say("hale_1"); p.say("hale_2")
      p.speaker("rui"); p.say("rui_hale")
      p.speaker("hale"); p.say("hale_3")
      p.setFlag("hale_told")
      p.giveItem(19, 2) -- FULL RESTORE x2
      p.setFlag("done"); p.setQuest("done")
      p.speaker(nil); p.say("end_note")
      p.unlock()
    end,
    after_rim = function(p) p.speaker("odell"); p.say("odell_after") end,
    -- the ash flats' west nook: HALE's dropped satchel (lore)
    satchel = function(p) p.speaker(nil); p.say("floor_note") end,
    -- (look runs: the scenes alone, no flags - the kit's scene frames)
    look_rim = function(p) scene(p, nil, { { eye = { 0, 130, 330 }, at = { 0, 30, 40 }, hold = 0.5 }, { eye = { 40, 150, 120 }, at = { 20, 50, -240 }, secs = 2.2, hold = 0.6 } }) end,
  },
}
