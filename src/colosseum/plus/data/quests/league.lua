-- COLOSSEUM+ CPLUS-LEAGUE-1 (tag "-- league1"): main quest "THE ORRE LEAGUE" (COLOSSEUM_PLUS.md 50). After all eight
-- circuit badges: the VICTORY GATE in WATCHTOWER MESA's flank on R13 THE STAR TRAIL (rider's left, where the mesa wall
-- meets the trail), kept by WARDEN HALVARD of the Orre Rangers. He opens it for a trainer with the eight badges AND the
-- RANGER CREST (ranger_rs8.crest: VICTORY ROAD needs every field move and every ranger call). Through VICTORY ROAD
-- (plus:vr_*) to the ORRE LEAGUE on the mesa's crown (plus:league_*; later rounds): the ELITE FOUR, the CHAMPION, the
-- HALL OF FAME, the RETRO RECOMPED credits, home to the OUTSKIRT STAND.
-- Round 1 builds: the gate + VR 1-3 (the WARDEN'S HALL, the BOULDER GALLERY, the BLIND DEEP).
-- league4 (round 3): TAMSIN rigs the rope line (part 3) -> VR's EXIT (plus:vr_exit) -> THE LEAGUE PLAZA (the HALL's
-- exterior) -> THE LOBBY (heal west, shop east, the GREAT DOOR: locks behind, league.e4_in) -> the first hall (a stub).
local BADGES = { badges = 8 }
local CREST = { flag = "ranger_rs8.crest" }
local OPEN = { flag = "league.gate" }
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
-- R13 road units (the survey, kit league1 out/s1): the mesa wall rises steeply from x ~ 250 at z 1780 .. 2140 (road
-- centre x ~ 90); the mouth sits at its foot, the way-back entry on the trail's shoulder facing the road
local MX, MZ = 190, 2000 -- the mesa's foot (x 160 is road height, x 200+ climbs 30 u+): the mouth set into the rise, not on it
-- league5: THE RUN (50.4): lobby -> hall1 -> m1 -> hall2 -> m2 -> hall3 -> m3 -> hall4 -> m4 -> the CHAMPION's chamber.
-- Each member room's far door opens on `league.beat_<id>` (PlusBattle sets it on the win); the doors behind stay locked
-- while `league.e4_in` stands; nobody heals inside (items only). A loss (the rows' lose = "continue") ends the run: back to
-- the LOBBY, the run's beat flags cleared, e4_in cleared - all five again next time. The great door clears them too.
local RUN = {
  { id = "e1_marisol", who = "marisol", npc = "m1_marisol" },
  { id = "e2_grier", who = "grier", npc = "m2_grier" },
  { id = "e3_soren", who = "soren", npc = "m3_soren" },
  { id = "e4_kaela", who = "kaela", npc = "m4_kaela" },
  { id = "champ_seraphine", who = "seraphine", npc = "ch_seraphine" },
}
local function runReset(p) for _, m in ipairs(RUN) do p.setFlag("beat_" .. m.id, false) end end
local function home(p) -- (the HALL OF FAME is the next round: the CHAMPION's staff walk the new CHAMPION down to the lobby)
  p.speaker(nil); p.say("champ_home")
  p.setFlag("e4_in", false)
  if p.warp then p.warp("plus:league_lobby", 2) end
end
-- league6: the CHAMPION's win opens the HALL OF FAME door (league.fame_open) and leaves the new CHAMPION's entry pending
-- (league.fame_pending: the fame room's walk-in scene); the run (e4_in) ends in the HALL OF FAME, not on the way down
local function fameOpen(p)
  p.setFlag("fame_open"); p.setFlag("fame_pending")
  sound(p, 0x2C)
  scene(p, nil, { { on = "ch_emblem", frame = "medium", from = 0, elev = 14, secs = 1.8, shake = 0.2 } }, { title = "league.fame_title" })
  p.speaker("seraphine"); p.say("champ_fame_go")
end
local function member(p, i)
  local m = RUN[i]
  p.speaker(m.who)
  if p.flag("beat_" .. m.id) then
    if i == #RUN and p.flag("fame_pending") then p.say("champ_fame_wait"); return end -- league6
    p.say(m.id .. "_beaten")
    if i == #RUN then home(p) end
    return
  end
  -- the walk-in shots (29's shot rule): the room, the member's medium, the two-shot
  scene(p, nil, {
    { on = m.npc, frame = "wide", from = 0, elev = 28, secs = 1.6 },
    { on = m.npc, frame = "medium", from = 12, elev = 10, secs = 1.4 },
    { on = { "player", m.npc }, frame = "two", secs = 1.0 },
  }, { title = "league." .. m.id .. "_name" })
  -- league6: after the first title the League's REMATCH teams (trainers/league.lua `rematch`, Lv 88-95)
  local again = p.flag("champion")
  p.speaker(m.who); p.say(again and (m.id .. "_intro2") or (m.id .. "_intro"))
  local r = p.trainer(m.id, again and { rematch = true } or nil)
  if r == "won" then
    p.speaker(m.who); p.say(again and (m.id .. "_after2") or (m.id .. "_after"))
    if i == #RUN then
      p.setFlag("champion")
      fameOpen(p) -- league6: (was: the beaten line + walked down to the lobby)
      return
    end
    sound(p, 0x2C)
    p.speaker(nil); p.say("door_opens")
  elseif r == "lost" or r == "whiteout" then
    p.speaker(nil); p.say("run_lost")
    runReset(p); p.setFlag("e4_in", false); p.heal()
    if p.warp then p.warp("plus:league_lobby", 2) end
    p.speaker(nil); p.say("run_lost_2")
  end
end
local function aOnly(fn) return function(p, arg) if not (arg and arg.byA) then return end; p.speaker(nil); fn(p) end end
local function ahead(i) return aOnly(function(p) p.say(p.flag("beat_" .. RUN[i].id) and "room_ahead_open" or "room_ahead_shut") end) end
local function line(key) return aOnly(function(p) p.say(key) end) end
return {
  kind = "quest",
  id = "league",
  title = "The Orre League",
  type = "main",
  chapter = "LEAGUE",
  offer = BADGES,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r13", x = MX - 40, z = MZ, label = "league.where" },
  giver = "halvard",
  flags = { "seen", "gate", "way_seen", "vd_winch", "vr_part2", "done", "vl_jet", "vp_met", "vr_part3", -- league3: + the UNDERLAKE jet, the camp, part 3
    "plaza", "lobby", "e4_in", "hall1_built", "champion", "fame_open",
    "fame_pending", "fame_done", "credits_seen" }, -- league6: the HALL OF FAME (the new CHAMPION's entry pending; the first entry made; the credits seen once = skippable) -- league5: + champion, fame_open (the HALL OF FAME door: the next round) (the CHAMPION beaten; the run's beat_* flags are PlusBattle's) -- league4 (hall1_built: round 4 opens the first member's door): the plateau reached, the LOBBY entered, through the great door (locked behind)
  martApi = true, -- league3: p.mart for the WELLSPRING camp's supply clerk (assets/Buildings)
  speakers = {
    halvard = { name = "halvard_name", npc = "league_halvard" },
    crew = { name = "vd_crew_name", npc = "vd_crew" },
    keeper = { name = "vp_keeper_name", npc = "vp_keeper" }, -- league3
    clerk = { name = "vp_clerk_name", npc = "vp_clerk" },    -- league3
    tamsin = { name = "vp_ranger_name", npc = "vp_ranger" }, -- league3
    guard = { name = "lp_guard_name", npc = "lp_guard" },     -- league4: the plaza
    bryce = { name = "lp_ranger_name", npc = "lp_ranger" },   -- league4
    nurse = { name = "nurse_name", npc = "lb_nurse" },        -- league4: the lobby
    shop = { name = "shop_name", npc = "lb_clerk" },          -- league4
    vet = { name = "lb_vet_name", npc = "lb_vet" },           -- league4
    fan = { name = "lb_fan_name", npc = "lb_fan" },           -- league4
    reporter = { name = "lb_reporter_name", npc = "lb_reporter" }, -- league4
    marisol = { name = "e1_marisol_name", npc = "m1_marisol" },        -- league5: THE ELITE FOUR + THE CHAMPION
    grier = { name = "e2_grier_name", npc = "m2_grier" },              -- league5
    soren = { name = "e3_soren_name", npc = "m3_soren" },              -- league5
    kaela = { name = "e4_kaela_name", npc = "m4_kaela" },              -- league5
    seraphine = { name = "champ_seraphine_name", npc = "ch_seraphine" }, -- league5
    archivist = { name = "fm_archivist_name", npc = "fm_archivist" },  -- league6: the HALL OF FAME's keeper of records
  },
  steps = {
    { id = "gate", text = "step_gate", flag = "gate", where = { room = "plus:road_r13", x = MX - 40, z = MZ }, npc = "league_halvard" },
    { id = "road", text = "step_road", flag = "vr_part2", where = { room = "plus:vr_deep", x = 0, z = -230 } },
    { id = "lake", text = "step_lake", flag = "vl_jet", where = { room = "plus:vr_lake", x = 0, z = -262 } },    -- league3
    { id = "spring", text = "step_spring", flag = "vr_part3", where = { room = "plus:vr_spring", x = 0, z = -112 } }, -- league3 (round 3 sets part 3)
    { id = "exit", text = "step_exit", flag = "plaza", where = { room = "plus:vr_exit", x = 0, z = -250 } },    -- league4
    { id = "hall", text = "step_hall", flag = "lobby", where = { room = "plus:league_plaza", x = 0, z = -180 } }, -- league4
    { id = "e4", text = "step_e4", flag = "e4_in", where = { room = "plus:league_lobby", x = 0, z = -110 } },     -- league4
    { id = "elite", text = "step_elite", flag = "beat_e4_kaela", where = { room = "plus:league_m1", x = 0, z = -100 } }, -- league5
    { id = "champ", text = "step_champ", flag = "champion", where = { room = "plus:league_champ", x = 0, z = -110 } },   -- league5
    { id = "fame", text = "step_fame", flag = "fame_done", where = { room = "plus:league_fame", x = 0, z = -96 } },      -- league6
  },
  roadMark = {
    room = "plus:road_r13", door = "to_vr_gate", open = OPEN,
    newDoor = { x = MX, y = 0, z = MZ, r = 14, h = 4000, to = { room = "plus:vr_gate", entry = 1 } },
    newEntry = { at = { MX - 70, 0, MZ, 270 }, backDoor = { room = "plus:vr_gate", door = "vg_out" } },
    decor = {
      { "road_pola.cave_mouth", MX + 22, MZ, 270, 1.3 },
      { "desert.rock_ledge", MX + 10, MZ - 90, 80, 0.6 }, { "desert.rock_ledge", MX + 10, MZ + 90, 260, 0.6 },
      { "desert.boulder_b", MX + 18, MZ - 78, 30, 0.6 }, { "desert.boulder_d", MX + 18, MZ + 80, 200, 0.55 }, -- (against the rise: clear of the warden's talk spot and the camera)
      { "original3.lantern_post", MX - 24, MZ - 36, 0, 1.0 }, { "original3.lantern_post", MX - 24, MZ + 36, 0, 1.0 },
      { "original3.signpost_old", MX - 60, MZ + 70, 270, 1.2 },
    },
    gate = { id = "league_gate_stone", look = "league.gate_closed", piece = "desert.rock_blocks", x = MX - 12, y = 0, z = MZ, f = 90, w = 60, d = 30, scale = 1.4,
      block = { x = MX - 12, z0 = MZ - 40, z1 = MZ + 40, depth = 30 } },
    trigger = { id = "league_gate_line", x = MX - 30, z = MZ, w = 12, d = 40, script = "league.gate_closed" },
  },
  roadAdds = {
    room = "plus:road_r13",
    npcs = {
      -- league2 (played q3): R13's camera sits ~88 u mesa-ward (+x) and ~25 u +z of Wes; from MX-62 / MZ-40 the talk
      -- spot put the eye INSIDE the closed stone gate (the frame filled by its rock) - the warden now stands on the
      -- road's shoulder south of the mouth: the eye lands at ~(MX-14, MZ-65), clear of the gate (MZ+-42) and the rocks
      { id = "league_halvard", char = 49, x = MX - 80, y = 0, z = MZ - 90, f = 270, talk = "league.talk_halvard", name = "league.halvard_name", when = BADGES },
    },
  },
  scripts = {
    gate_closed = function(p)
      if p.flag("gate") then return end
      p.speaker(nil)
      p.say("gate_closed")
    end,
    talk_halvard = function(p)
      p.speaker("halvard")
      if p.flag("gate") then p.say("halvard_after"); return end
      if not p.flag("seen") then p.setFlag("seen"); p.setQuest("active"); p.say("halvard_1"); p.say("halvard_2") end
      local crest = p.flag("ranger_rs8.crest")
      if not crest then p.say("halvard_no_crest"); return end
      p.say("halvard_ok")
      p.setFlag("gate")
      sound(p, 0x2C)
      scene(p, nil, {
        { on = "league_gate_stone", frame = "medium", from = -30, elev = 18, secs = 1.6, say = "gate_opens", shake = 0.6 },
        { on = { "player", "league_halvard" }, frame = "two", secs = 1.0, say = "halvard_go", who = "halvard" },
      }, { title = "league.scene_gate" })
    end,
    badge_way = function(p, arg)
      if not (arg and arg.byA) then return end -- an A-object, never a walk-in
      p.speaker(nil)
      p.say("way_look")
      if not p.flag("way_seen") then p.setFlag("way_seen"); p.say("way_lit") end
    end,
    vd_crew = function(p)
      p.speaker("crew")
      if p.flag("vr_part2") then p.say("crew_after_open"); return end -- league3
      if p.flag("vd_winch") then -- league3: with the winch running the crew sets the last brace - the shoring opens
        p.say("crew_after_winch"); p.say("crew_open"); p.setFlag("vr_part2"); sound(p, 0x2C)
        scene(p, nil, { { on = "vd_shoring", frame = "medium", from = -20, elev = 16, secs = 1.4, shake = 0.4 } }, { title = "league.step_lake" })
        return
      end
      p.say("crew_1")
      p.say("crew_2")
    end,
    -- league3: WELLSPRING CAMP (VR 6)
    vp_keeper = function(p)
      p.speaker("keeper")
      if not p.flag("vp_met") then p.setFlag("vp_met"); p.say("keeper_hi") end
      if p.yesno("keeper_rest") then p.heal(); p.say("keeper_rested") end
      if p.yesno("keeper_save") then if p.save() then p.say("keeper_saved") else p.say("keeper_not_saved") end end
    end,
    vp_clerk = function(p)
      p.speaker("clerk")
      p.say("clerk_hi")
      if p.mart then p.mart(3) end
      p.say("clerk_bye")
    end,
    vp_ranger = function(p)
      p.speaker("tamsin")
      if p.flag("vr_part3") then p.say("tamsin_rigged"); return end -- league4
      p.say("tamsin_1")
      -- league4: once HOLLIS (the climb's foot) is beaten, TAMSIN rigs the rope line up the GREAT FACE: part 3 opens
      if not p.flag("beat_vr_vet_hollis") then p.say("tamsin_wait"); return end
      p.say("tamsin_rig"); p.setFlag("vr_part3"); sound(p, 0x2C)
      scene(p, nil, { { on = "vp_way", frame = "medium", from = -20, elev = 22, secs = 1.6, shake = 0.2 } }, { title = "league.scene_rope" })
      p.speaker("tamsin"); p.say("tamsin_rigged")
    end,
    spring = function(p, arg)
      if not (arg and arg.byA) then return end -- an A-object (TouchText), never a walk-in
      p.speaker(nil)
      p.say("spring_look")
      if p.yesno("spring_ask") then p.heal(); sound(p, 0x2C); p.say("spring_done") end
    end,
    -- league4: VICTORY ROAD's EXIT, THE LEAGUE PLAZA, THE LOBBY, the first hall (stub)
    plaza_in = function(p)
      if p.flag("plaza") then return end
      p.setFlag("plaza")
      scene(p, nil, {
        { on = "lp_hall", frame = "wide", from = 0, elev = 30, secs = 2.4 },
        { on = "lp_dome", frame = "medium", from = 12, elev = 20, secs = 1.6 },
      }, { title = "league.step_hall" })
    end,
    ve_rope = function(p, arg)
      if not (arg and arg.byA) then return end -- an A-object, never a walk-in
      p.speaker(nil); p.say("ve_rope_look")
    end,
    lp_guard = function(p) p.speaker("guard"); p.say("lp_guard"); p.say("lp_guard_2") end,
    lp_ranger = function(p) p.speaker("bryce"); p.say("lp_ranger") end,
    plaza_stone = function(p, arg)
      if not (arg and arg.byA) then return end -- an A-object, never a walk-in
      p.speaker(nil); p.say("plaza_stone")
    end,
    lobby_in = function(p) if not p.flag("lobby") then p.setFlag("lobby") end end,
    lb_nurse = function(p)
      p.speaker("nurse")
      p.say("nurse_hi")
      if p.yesno("nurse_ask") then p.heal(); sound(p, 0x2C); p.say("nurse_done") end
      if p.yesno("nurse_save") then if p.save() then p.say("nurse_saved") else p.say("nurse_not_saved") end end
    end,
    lb_clerk = function(p)
      p.speaker("shop"); p.say("shop_hi")
      if p.mart then p.mart(10) end
      p.say("shop_bye")
    end,
    lb_vet = function(p) p.speaker("vet"); p.say("lb_vet") end,
    lb_fan = function(p) p.speaker("fan"); p.say("lb_fan") end,
    lb_reporter = function(p) p.speaker("reporter"); p.say("lb_reporter") end,
    lb_statue = function(p, arg)
      if not (arg and arg.byA) then return end
      p.speaker(nil); p.say("lb_statue")
    end,
    -- THE GREAT DOOR: A -> the warning, a YES / NO; YES = league.e4_in (the door locks behind) and through to the first hall
    great_door = function(p, arg)
      if not (arg and arg.byA) then return end
      p.speaker(nil)
      if p.flag("e4_in") then p.say("lb_door_shut"); return end
      p.say("lb_door_look"); p.say("lb_door_warn")
      if not p.yesno("lb_door_ask") then p.say("lb_door_no"); return end
      runReset(p) -- league5: a new run - all five again
      p.setFlag("e4_in"); sound(p, 0x2C)
      if p.warp then p.warp("plus:league_hall1", 1) end
    end,
    h1_back = function(p, arg)
      if not (arg and arg.byA) then return end
      p.speaker(nil); p.say("h1_door_back")
    end,
    h1_ahead = line("h1_door_ahead_open"), -- league5: the first member's door is open (the round-3 stub's aide is gone)
    -- league5: THE RUN - the members, the doors, the halls' plaques, the rooms' look lines
    e1_marisol = function(p) member(p, 1) end,
    e2_grier = function(p) member(p, 2) end,
    e3_soren = function(p) member(p, 3) end,
    e4_kaela = function(p) member(p, 4) end,
    champ_seraphine = function(p) member(p, 5) end,
    m1_ahead = ahead(1), m2_ahead = ahead(2), m3_ahead = ahead(3), m4_ahead = ahead(4),
    room_back = line("room_back"), hall_back = line("hall_back"), hall_ahead = line("hall_ahead"),
    champ_back = line("champ_back"), champ_fame = line("champ_fame_shut"),
    -- league6: THE HALL OF FAME (plus:league_fame): up to the machine -> healed -> the record -> SAVE -> the RETRO
    -- RECOMPED credits -> the OUTSKIRT STAND (the disc's S1_out, entry 1: the diner's door). The run ends here.
    fame_register = function(p)
      if not p.flag("fame_pending") then return end
      scene(p, nil, {
        { on = "fm_mainframe", frame = "wide", from = 0, elev = 26, secs = 2.4 },
        { on = "fm_healer", frame = "medium", from = 14, elev = 14, secs = 1.6 },
      }, { title = "league.fame_title" })
      p.speaker("seraphine"); p.say("fame_s1")
      p.speaker("archivist"); p.say("fame_a1")
      p.speaker(nil); p.say("fame_place")
      p.heal(); sound(p, 0x2C)
      scene(p, nil, { { on = "fm_healer", frame = "close", from = 0, elev = 18, secs = 1.6, shake = 0.15 } })
      p.speaker("archivist"); p.say("fame_a2")
      local n = p.fameRecord and p.fameRecord() or 0
      p.speaker("archivist"); p.say("fame_a3", { n = n })
      p.speaker("seraphine"); p.say("fame_s2")
      -- the run is over: the door shuts behind the record, the next challenge starts from all five
      p.setFlag("fame_pending", false); p.setFlag("fame_open", false); p.setFlag("e4_in", false); runReset(p)
      if not p.flag("fame_done") then p.setFlag("fame_done"); p.setQuest("done") end
      p.speaker(nil)
      if p.yesno("fame_save_ask") then if p.save() then p.say("fame_saved") else p.say("fame_not_saved") end end
      if p.credits then p.credits() end
      if p.fade then p.fade("out", 0.05) end
      if p.creditsEnd then p.creditsEnd() end
      p.warp("S1_out", 1)
      if p.fade then p.fade("in", 0.8) end
      p.speaker(nil); p.say("fame_home")
    end,
    fame_machine = aOnly(function(p)
      p.say("fame_machine_look")
      if p.fameCount and p.fameCount() > 0 and p.yesno("fame_view_ask") then p.fameView() end
    end),
    fame_console = line("fame_console"), fame_look = line("fame_look"),
    fm_archivist = function(p)
      p.speaker("archivist")
      if p.flag("fame_pending") then p.say("fame_a_wait"); return end
      p.say("fame_a_after", { n = p.fameCount and p.fameCount() or 0 })
      if p.fameCount and p.fameCount() > 0 and p.yesno("fame_view_ask") then p.fameView() end
    end,
    fm_seraphine = function(p) p.speaker("seraphine"); p.say("fame_s_wait") end,
    -- the lobby's PC: the HALL OF FAME records (after the first entry)
    fame_terminal = aOnly(function(p)
      if not (p.fameCount and p.fameCount() > 0) then p.say("fame_terminal_none"); return end
      p.say("fame_terminal")
      if p.yesno("fame_view_ask") then p.fameView() end
    end),
    hall_plaque_2 = line("hall_plaque_2"), hall_plaque_3 = line("hall_plaque_3"), hall_plaque_4 = line("hall_plaque_4"),
    m1_look = line("m1_look"), m2_look = line("m2_look"), m3_look = line("m3_look"), m4_look = line("m4_look"), champ_look = line("champ_look"),
  },
}
