-- COLOSSEUM+ POSTGAME round 7: side quest SQ56 "Hunter's Bounty" (TRN, chapter E14; COLOSSEUM_PLUS.md 4 - "desert camps,
-- retrieval team intel"). Offered after E14 (`e14.done`): CAPTAIN VANE walked into the mirror, but the last of the Collector's
-- RETRIEVAL TEAM fled east of the GLASS FLATS with the team's half-track and two Shadow POKeMON. The ORRE RANGERS hold the
-- team's old camp now; RANGER IDRIS has posted a BOUNTY on the three who are left.
--   IDRIS's BOUNTY BOARD (the flats' camp) -> the SCORCH WASH (plus:sq56_wash, through a new mouth in the flats' east
--   bank: this file's roomAdds) -> HUNTER LORNE (the wash floor) -> P1 THE DRIFT (FLYING) -> HUNTER KAYA (+ Shadow TAUROS
--   sh154) -> P2 THE SNARE LINE (three stakes drop the net) -> TRAPPER CHIEF ODRIC (+ Shadow SNORLAX sh155) -> he runs; the
--   half-track's DISPATCH CONSOLE: VANE's last orders (the intel) -> IDRIS: the bounty.
-- Scenes (SceneCam): the wash's first sight, the net dropping, ODRIC's reveal by the half-track, his flight, the dispatch
-- read back at the board. The flats' room file (RAYQUAZA's) is not edited: everything there is joined here (roomAdds).
local OFFER = { all = { { flag = "e14.done" }, { credits = true } } } -- cpcred1: E14 moved before the credits; SQ56 (Lv 72-74) stays post-game
local ASKED = { all = { OFFER, { flag = "sq56.asked" } } }
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
-- the flats' east bank: the way into the wash beside the camp (x 440 = the flats' east edge)
local MOUTH = { x = 424, z = 40 }
local function stake(p, which)
  p.speaker(nil)
  if p.flag("net_down") then p.say("stake_done"); return end
  if p.flag("stake_" .. which) then p.say("stake_pulled"); return end
  p.say("stake_look")
  if not p.yesno("stake_ask") then return end
  p.setFlag("stake_" .. which)
  sound(p, 0x47)
  local n = (p.flag("stake_a") and 1 or 0) + (p.flag("stake_b") and 1 or 0) + (p.flag("stake_c") and 1 or 0)
  if n < 3 then p.say("stake_" .. n); return end
  -- the third cord goes: the net drops off the west stair
  p.setFlag("net_down")
  sound(p, 0x3CA)
  scene(p, nil, {
    { on = "sq56_net", frame = "medium", from = 10, elev = 22, secs = 0, say = "net_drop", shake = 0.4 },
    { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_net", who = "rui" },
  })
end
return {
  kind = "quest",
  id = "sq56",
  title = "Hunter's Bounty",
  type = "side",
  chapter = "E14",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e14_flats", x = 300, z = 0, label = "sq56.where" },
  giver = "idris",
  flags = { "asked", "seen", "beat_lorne", "drift", "beat_kaya", "stake_a", "stake_b", "stake_c", "net_down", "beat_odric",
    "odric_gone", "snagged_tauros", "snagged_snorlax", "intel", "done" },
  speakers = {
    rui = { name = "rui_name" },
    idris = { name = "idris_name", npc = "sq56_idris" },
    odric = { name = "odric_name", npc = "sq56_odric" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:e14_flats", x = 300, z = 0 }, npc = "sq56_idris" },
    { id = "wash", text = "step_wash", flag = "seen", where = { room = "plus:e14_flats", x = MOUTH.x, z = MOUTH.z } },
    { id = "lorne", text = "step_lorne", flag = "beat_lorne", where = { room = "plus:sq56_wash", x = -128, z = 118 } },
    { id = "kaya", text = "step_kaya", flag = "beat_kaya", where = { room = "plus:sq56_wash", x = 70, z = -136 } },
    { id = "net", text = "step_net", flag = "net_down", where = { room = "plus:sq56_wash", x = -60, z = -158 } },
    { id = "odric", text = "step_odric", flag = "beat_odric", where = { room = "plus:sq56_wash", x = 0, z = -300 } },
    { id = "intel", text = "step_intel", flag = "intel", where = { room = "plus:sq56_wash", x = 130, z = -306 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:e14_flats", x = 300, z = 0 }, npc = "sq56_idris" },
  },
  -- the GLASS FLATS (RAYQUAZA's room: nothing in its file changes): RANGER IDRIS at the old retrieval camp's console, the
  -- BOUNTY BOARD, the wash's mouth in the east bank (lantern posts, rocks, a cairn) - all only once E14 is done
  roomAdds = {
    { room = "plus:e14_flats",
      doors = { { id = "to_sq56_wash", x = MOUTH.x, y = 0, z = MOUTH.z, r = 14, to = { room = "plus:sq56_wash", entry = 1 }, when = OFFER } },
      entries = { { key = "sq56_back", at = { MOUTH.x - 30, 0, MOUTH.z, 270 }, backDoor = { room = "plus:sq56_wash", door = "to_flats" } } },
      npcs = { { id = "sq56_idris", char = 19, x = 300, y = 0, z = 0, f = 270, talk = "sq56.talk_idris", name = "sq56.idris_name", when = OFFER } },
      obstacles = {
        { id = "sq56_board", kind = "sign", x = 300, y = 0, z = -34, f = 0, look = "sq56.board_look", piece = "bk_outskirt.sign", when = OFFER },
        { id = "sq56_mouth_sign", kind = "sign", x = MOUTH.x - 30, y = 0, z = MOUTH.z + 30, f = 270, look = "sq56.mouth_sign", piece = "original3.signpost_old", when = OFFER },
      },
      triggers = {
        { id = "sq56_board_at", x = 300, y = 0, z = -18, w = 16, d = 10, script = "sq56.board", when = OFFER, uxHint = "clue" },
      },
      props = {
        { id = "sq56_mouth_post_n", piece = "original3.lantern_post", x = MOUTH.x - 6, y = 0, z = MOUTH.z - 26, f = 270, when = OFFER },
        { id = "sq56_mouth_post_s", piece = "original3.lantern_post", x = MOUTH.x - 6, y = 0, z = MOUTH.z + 26, f = 270, when = OFFER },
        { id = "sq56_mouth_rk_n", piece = "desert.rock_pair_low", x = MOUTH.x + 4, y = 0, z = MOUTH.z - 52, f = 90, scale = 0.6 },
        { id = "sq56_mouth_rk_s", piece = "desert.boulder_c", x = MOUTH.x + 4, y = 0, z = MOUTH.z + 54, f = 270, scale = 0.6 },
        { id = "sq56_mouth_cairn", piece = "desert.rock_stack", x = MOUTH.x - 20, y = 0, z = MOUTH.z - 40, f = 0, scale = 0.5 },
        { id = "sq56_ranger_lamp", piece = "lights.barrel_lantern", x = 318, y = 0, z = 16, f = 0, solid = false, when = OFFER },
      },
    },
  },
  scripts = {
    board = function(p)
      p.speaker(nil)
      p.say("board_read")
      if p.flag("done") then p.say("board_done"); return end
      if p.flag("asked") then p.say("board_marks", { n = (p.flag("beat_lorne") and 1 or 0) + (p.flag("beat_kaya") and 1 or 0) + (p.flag("beat_odric") and 1 or 0) }); return end
      p.say("board_idris")
    end,
    talk_idris = function(p)
      p.speaker("idris")
      if p.flag("done") then p.say("idris_after"); return end
      if p.flag("intel") then
        p.say("idris_back_1")
        -- the dispatch read back at the board (the chapter's ending beat)
        scene(p, nil, {
          { on = { "sq56_idris", "e14_tent2" }, frame = "two", from = 10, elev = 16, secs = 0, say = "idris_read", who = "idris" },
          { on = "sq56_idris", frame = "medium", from = 300, elev = 20, secs = 1.4, say = "dispatch_1" },
          { on = "player", frame = "medium", from = 320, elev = 18, secs = 1.0, say = "dispatch_2" },
          { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_dispatch", who = "rui" },
          { on = "sq56_idris", frame = "medium", from = 0, elev = 14, secs = 1.0, say = "idris_back_2", who = "idris" },
        }, { title = "sq56.scene_dispatch" })
        p.speaker("idris")
        p.say("idris_bounty")
        p.giveItem(110, 3) -- NUGGET (the bounty, paid in the rangers' way)
        p.giveItem(19, 2) -- FULL RESTORE
        p.giveItem(68, 1) -- RARE CANDY
        p.setFlag("done"); p.setQuest("done")
        p.say("idris_keep")
        return
      end
      if not p.flag("asked") then
        for _, l in ipairs({ "idris_1", "idris_2", "idris_3" }) do p.say(l) end
        p.setFlag("asked"); p.setQuest("active")
        return
      end
      if p.flag("beat_odric") then p.say("idris_console"); return end
      p.say("idris_wait")
    end,
    arrive = function(p)
      if p.flag("seen") then return end
      scene(p, "sq56.seen", {
        { on = "player", frame = "high", from = 0, elev = 40, dist = 260, say = "arrive_first" },
        { on = { "sq56_lorne_tent", "sq56_lorne_fire" }, frame = "wide", from = 20, elev = 26, secs = 2.0, say = "arrive_camp" },
        { on = "sq56_halftrack", frame = "wide", from = 0, elev = 30, secs = 2.4, say = "arrive_track" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_arrive", who = "rui" },
      }, { title = "sq56.scene_title" })
    end,
    aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    stake_a = function(p) stake(p, "a") end,
    stake_b = function(p) stake(p, "b") end,
    stake_c = function(p) stake(p, "c") end,
    odric = function(p)
      p.speaker("odric")
      if p.flag("beat_odric") then return end
      scene(p, "sq56.odric_seen", {
        { on = { "sq56_odric", "sq56_halftrack" }, frame = "wide", from = 0, elev = 34, secs = 0, say = "odric_reveal", who = "odric", alert = "sq56_odric" },
        { on = "sq56_halftrack", frame = "medium", from = 20, elev = 30, secs = 1.4, say = "odric_crate", who = "odric" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_odric", who = "rui" },
      })
      p.speaker("odric")
      p.say("odric_intro")
      local r = p.trainer("odric")
      if p.flag("shadow.snag_sh155") then p.setFlag("snagged_snorlax") end
      if r ~= "won" then return end
      p.setFlag("beat_odric")
      -- HIS FLIGHT: up the gully north-east, the half-track left behind
      scene(p, nil, {
        { on = "sq56_odric", frame = "medium", from = 0, elev = 14, secs = 0, say = p.flag("snagged_snorlax") and "odric_snagged" or "odric_lost", who = "odric" },
      })
      p.walk("sq56_odric", 220, -350)
      p.setFlag("odric_gone")
      scene(p, nil, {
        { on = "sq56_halftrack", frame = "medium", from = 340, elev = 30, secs = 0, say = "odric_gone" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_gone", who = "rui" },
      })
    end,
    console = function(p)
      p.speaker(nil)
      if p.flag("intel") then p.say("console_after"); return end
      if not p.flag("beat_odric") then p.say("console_guarded"); return end
      p.say("console_open")
      p.setFlag("intel")
      p.say("console_log")
      p.speaker("rui"); p.say("rui_console"); p.speaker(nil)
    end,
  },
}
