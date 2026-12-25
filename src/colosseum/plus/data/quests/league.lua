-- COLOSSEUM+ CPLUS-LEAGUE-1 (tag "-- league1"): main quest "THE ORRE LEAGUE" (COLOSSEUM_PLUS.md 50). After all eight
-- circuit badges: the VICTORY GATE in WATCHTOWER MESA's flank on R13 THE STAR TRAIL (rider's left, where the mesa wall
-- meets the trail), kept by WARDEN HALVARD of the Orre Rangers. He opens it for a trainer with the eight badges AND the
-- RANGER CREST (ranger_rs8.crest: VICTORY ROAD needs every field move and every ranger call). Through VICTORY ROAD
-- (plus:vr_*) to the ORRE LEAGUE on the mesa's crown (plus:league_*; later rounds): the ELITE FOUR, the CHAMPION, the
-- HALL OF FAME, the RETRO RECOMPED credits, home to the OUTSKIRT STAND.
-- Round 1 builds: the gate + VR 1-3 (the WARDEN'S HALL, the BOULDER GALLERY, the BLIND DEEP).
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
  flags = { "seen", "gate", "way_seen", "vd_winch", "vr_part2", "done" },
  speakers = {
    halvard = { name = "halvard_name", npc = "league_halvard" },
    crew = { name = "vd_crew_name", npc = "vd_crew" },
  },
  steps = {
    { id = "gate", text = "step_gate", flag = "gate", where = { room = "plus:road_r13", x = MX - 40, z = MZ }, npc = "league_halvard" },
    { id = "road", text = "step_road", flag = "vr_part2", where = { room = "plus:vr_deep", x = 0, z = -230 } },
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
      p.say(p.flag("vd_winch") and "crew_after_winch" or "crew_1")
      p.say("crew_2")
    end,
  },
}
