-- COLOSSEUM+ round 17: chapter P1 "LAST JOB" - the PROLOGUE's MAIN quest (COLOSSEUM_PLUS.md 3.4 P1, 9 #1, 4 SQ01-SQ02).
-- Played as Wes inside Team Snagem's hideout a few days before the game's opening, and handed over to the opening itself
-- (plus/prologue/Prologue: opt-in on a + NEW GAME; no save during it; the opening's state is a fresh new game's).
-- The rooms are the disc hideout's own (S2_* by reference: the ground floor, the boss's lounge, the yard) with the
-- "before" layer - the gang still living there: grunts, bunks, lamps, crates, the lounge's table - plus one NEW room, the
-- CANYON ROAD down to a homestead.
-- The story (ours): GONZAP sends Wes on one last "collection" - the homestead's ZIGZAGOON that sniffs out water in the dry
-- canyon. BRISK, a grunt who wants Wes's place, rides along to watch. Wes sees the girl who raised it, tells the family to
-- hide it in the old well and tells BRISK it ran off; BRISK does not buy it (a battle). Back at the hideout GONZAP sends
-- Wes away empty-handed; JORY whispers that the gang's new portable SNAG MACHINE sits in a crate under the gang's banner in the lounge. Wes stands in
-- front of it - and the disc's opening begins (p.prologueEnd: the opening movie, then the game's own NEW GAME).
-- Party: the new game's own (ESPEON, UMBREON); nothing from the prologue is kept in the game (the opening starts fresh).
-- Rewards (3.4): none kept in the party; a journal page (the chapter, its lore) and a BIKE PAINT (+ var `p1.paint`).
-- Main-plot characters keep their arcs (3.2): GONZAP only in his role, original lines; JORY, BRISK, the homestead's
-- family and the gang's hands are new characters.
local OPT = { flag = "p1.optin" }
local ASKED = { flag = "p1.asked" }
-- a hand of the gang offers a sparring match (optional); once beaten, a line
local function spar(p, flag, tr)
  p.speaker("grunt")
  if p.flag(flag) then p.say(tr .. "_after"); return end
  p.say(tr .. "_ask")
  if not p.yesno("spar_ask") then p.say("spar_no"); return end
  local r = p.trainer(tr)
  if r == "won" then p.setFlag(flag); p.speaker("grunt"); p.say(tr .. "_beaten") end
end
return {
  kind = "quest",
  id = "p1",
  title = "Last Job",
  type = "main",
  chapter = "P1",
  offer = OPT,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:p1_hall", x = 34, z = -100, label = "p1.where" },
  giver = "jory",
  flags = { "optin", "intro", "asked", "met_brisk", "canyon", "homestead", "hid", "beat_brisk", "reported", "whisper", "machine", "done",
    "spar1", "spar2", "spar3", "lore_board", "lore_ledger", "lore_photo",
    "lounge_seen", "yard_seen", "night_seen", "charge", "blown", "breach_seen" }, -- (round 18)
  vars = { "state", "paint" },
  speakers = {
    jory = { name = "jory_name", npc = "p1_jory" },
    gonzap = { name = "gonzap_name", npc = "p1_gonzap" },
    brisk = { name = "brisk_name", npc = "p1_brisk" },
    mira = { name = "mira_name", npc = "p1_mira" },
    osker = { name = "osker_name", npc = "p1_osker" },
    grunt = { name = "grunt_name" },
    cook = { name = "cook_name", npc = "p1_cook" },
  },
  steps = {
    { id = "boss", text = "step_boss", flag = "asked", where = { room = "plus:p1_lounge", x = 26, z = 46 } },
    { id = "yard", text = "step_yard", flag = "canyon", where = { room = "plus:p1_yard", x = 110, z = 534 } }, -- cpprofix1 (the yard's gate moved out of the rock; was -100, 540)
    { id = "home", text = "step_home", flag = "homestead", where = { room = "plus:p1_canyon", x = 0, z = -220 } },
    { id = "brisk", text = "step_brisk", flag = "beat_brisk", where = { room = "plus:p1_canyon", x = 0, z = -150 } },
    { id = "report", text = "step_report", flag = "reported", where = { room = "plus:p1_lounge", x = 0, z = 44 } },
    { id = "jory", text = "step_jory", flag = "whisper", where = { room = "plus:p1_hall", x = 34, z = -100 } },
    { id = "vault", text = "step_vault", flag = "blown", where = { room = "plus:p1_hall", x = 59, z = -58 } },
    { id = "machine", text = "step_machine", flag = "machine", where = { room = "plus:p1_snag", x = 2, z = 24 } },
  },
  scripts = {
    -- the chapter's first scene (plus/prologue/Prologue starts it on the first frame in the bunk room)
    intro = function(p)
      p.lock()
      p.prologueCard({ "card_1", "card_2", "card_3" })
      p.wait(3.4)
      p.setFlag("intro")
      p.setQuest("active")
      -- SCENE (round 18): the hideout, the night before the job - the camera comes down the north hall into the bunk room
      p.proCam({ x = 2, z = -60, yaw = 200, pitch = 58, dist = 210, secs = 0.01 })
      p.wait(0.2)
      p.proCam({ x = 30, z = -100, yaw = 150, pitch = 40, dist = 120, secs = 3.2 })
      p.wait(3.3)
      p.proCam({ x = 40, y = -4, z = -106, yaw = 20, pitch = 56, dist = 84, secs = 1.4 })
      p.walk("p1_jory", 38, -106)
      p.face("p1_jory", "player")
      p.proAlert("p1_jory")
      p.wait(0.6)
      p.speaker("jory")
      p.say("jory_wake")
      p.speaker("player")
      p.say("wes_wake")
      p.speaker("jory")
      p.say("jory_boss")
      p.speaker(nil)
      p.proCamEnd(0.9)
      p.unlock()
    end,
    talk_jory = function(p)
      p.speaker("jory")
      p.face("p1_jory", "player")
      if p.flag("reported") then
        if not p.flag("whisper") then
          -- SCENE: the whisper - the bunk room's lights low, JORY close, the charge passed over
          p.lock()
          p.proCam({ x = 38, y = -4, z = -106, yaw = 20, pitch = 56, dist = 84, secs = 1.0 })
          p.wait(1.0)
          p.say("jory_whisper")
          p.speaker(nil); p.say("charge_get")
          p.setFlag("charge")
          p.setFlag("whisper")
          p.speaker("jory"); p.say("jory_night")
          p.proCamEnd(0.8)
          p.speaker(nil)
          p.unlock()
        else p.say("jory_whisper_again") end
        return
      end
      if p.flag("asked") then p.say("jory_job"); return end
      p.say("jory_boss_again")
    end,
    -- the lounge on first sight (SCENE: the length of the room, to the boss at his desk)
    lounge_first = function(p)
      if p.flag("lounge_seen") then return end
      p.setFlag("lounge_seen")
      p.lock()
      p.proCam({ x = 0, y = 0, z = -40, yaw = 0, pitch = 58, dist = 150, secs = 0.01 })
      p.wait(0.2)
      p.proCam({ x = 0, y = -4, z = 30, yaw = 340, pitch = 56, dist = 110, secs = 3.0 })
      p.speaker(nil); p.say("lounge_look")
      p.proCamEnd(1.0)
      p.unlock()
    end,
    -- the yard on first sight (SCENE: the hideout's front in the cliff, as the opening movie first shows it)
    yard_first = function(p)
      if p.flag("yard_seen") then return end
      p.setFlag("yard_seen")
      p.lock()
      p.proCam({ x = 4, z = 40, yaw = 10, pitch = 14, dist = 230, secs = 0.01 })
      p.wait(0.2)
      p.proCam({ x = 4, z = 60, yaw = 350, pitch = 22, dist = 150, secs = 3.2 })
      p.speaker(nil); p.say("yard_look")
      p.proCam({ x = -60, z = 470, yaw = 20, pitch = 30, dist = 200, secs = 2.2 })
      p.wait(2.2)
      p.say("yard_road")
      p.proCamEnd(1.2)
      p.unlock()
    end,
    -- GONZAP at his desk: the briefing (SCENE), then the report
    talk_gonzap = function(p)
      p.speaker("gonzap")
      p.face("p1_gonzap", "player")
      if p.flag("reported") then p.say("gonzap_after"); return end
      if p.flag("beat_brisk") then
        p.lock()
        p.proCam({ x = 22, y = -4, z = 44, yaw = 250, pitch = 56, dist = 84, secs = 1.0 })
        p.say("gonzap_report")
        p.speaker("player"); p.say("wes_report")
        p.speaker("gonzap"); p.say("gonzap_dismiss")
        p.proShake(1.2, 0.4)
        p.say("gonzap_machine")
        p.setFlag("reported")
        p.speaker(nil); p.say("report_after")
        p.proCamEnd(0.8)
        p.unlock()
        return
      end
      if p.flag("asked") then p.say("gonzap_go"); return end
      p.lock()
      p.proCam({ x = 24, y = -4, z = 46, yaw = 250, pitch = 56, dist = 84, secs = 1.2 })
      p.wait(1.2)
      p.say("gonzap_job")
      p.proCam({ x = 18, y = -4, z = 44, yaw = 250, pitch = 56, dist = 84, secs = 1.0 })
      p.speaker("player"); p.say("wes_job")
      p.proCam({ x = 24, y = -2, z = 46, yaw = 250, pitch = 56, dist = 84, secs = 0.8 })
      p.speaker("gonzap"); p.say("gonzap_brisk")
      p.setFlag("asked")
      p.speaker(nil)
      p.proCamEnd(0.8)
      p.unlock()
    end,
    -- the night shift, first sight (SCENE: down the halls to each guard's post)
    night = function(p)
      if p.flag("night_seen") then return end
      p.setFlag("night_seen")
      p.lock()
      p.proCam({ x = 2, y = -2, z = -112, yaw = 20, pitch = 56, dist = 90, secs = 1.4 })
      p.wait(1.0)
      p.proAlert("p1_guard_n")
      p.speaker(nil); p.say("night_n")
      p.proCam({ x = 8, y = -2, z = -14, yaw = 20, pitch = 56, dist = 100, secs = 1.6 })
      p.wait(1.6)
      p.say("night_w")
      p.proCam({ x = 52, y = -2, z = -58, yaw = 330, pitch = 56, dist = 110, secs = 1.8 })
      p.wait(1.8)
      p.say("night_v")
      p.proCamEnd(1.0)
      p.say("night_hint")
      p.unlock()
    end,
    -- the hall's way out at night: not now
    no_leave = function(p) p.speaker(nil); p.say("night_stay") end,
    -- the vault's door by day
    vault_shut = function(p) p.speaker("grunt"); p.say("vault_day") end,
    -- the vault door at night: the charge (SCENE: set, back off, the blast) -> through the breach
    vault = function(p)
      if p.flag("blown") then return end
      if not p.flag("charge") then p.speaker(nil); p.say("vault_locked"); return end
      p.speaker(nil)
      if not p.yesno("vault_ask") then return end
      p.lock()
      p.proFace(90)
      p.proCam({ x = 56, y = -2, z = -58, yaw = 270, pitch = 56, dist = 84, secs = 0.8 })
      p.say("vault_set")
      p.proWalk(36, -58, 4)
      p.proFace(90)
      p.proCam({ x = 50, y = -2, z = -58, yaw = 270, pitch = 56, dist = 90, secs = 0.8 })
      p.wait(1.0)
      p.proSfx(0x47)
      p.proShake(4, 1.2)
      p.fade("out", 0.15)
      p.setFlag("blown")
      p.wait(0.6)
      p.say("vault_boom")
      p.warp("plus:p1_snag", 1)
      p.fade("in", 0.8) -- (the blast's white-out lifts on the vault side of the wall)
    end,
    -- the vault through the breach (SCENE: the smoke, the cage, the machine's red light)
    breach = function(p)
      if p.flag("breach_seen") then return end
      p.setFlag("breach_seen")
      p.lock()
      p.proCam({ x = 0, z = 46, yaw = 0, pitch = 56, dist = 84, secs = 0.01 })
      p.wait(0.3)
      p.proShake(1.5, 0.8)
      p.proCam({ x = -10, z = 26, yaw = 120, pitch = 56, dist = 84, secs = 2.6 })
      p.wait(1.4)
      p.proAlert("player")
      p.speaker(nil); p.say("breach_look")
      p.proCam({ x = -12, z = 24, yaw = 90, pitch = 56, dist = 84, secs = 1.4 })
      p.wait(1.4)
      p.say("machine_look")
      p.proCamEnd(1.0)
      p.say("breach_hint")
      p.unlock()
    end,
    -- the lounge's door line before the job (the boss is busy until Wes has been called)
    lounge_in = function(p)
      if p.flag("asked") then return end
      p.speaker("grunt"); p.say("lounge_guard")
    end,
    -- BRISK at the yard gate
    talk_brisk_yard = function(p)
      p.speaker("brisk")
      p.face("p1_brisk_yard", "player")
      if not p.flag("asked") then p.say("brisk_idle"); return end
      if not p.flag("met_brisk") then p.say("brisk_meet"); p.setFlag("met_brisk"); return end
      p.say("brisk_go")
    end,
    -- the yard's way out to the canyon road: shut until the job
    gate_closed = function(p)
      if p.flag("asked") then return end
      p.speaker("grunt"); p.say("gate_shut")
    end,
    -- the canyon road: in
    canyon = function(p)
      if p.flag("canyon") then return end
      p.setFlag("canyon")
      p.speaker("brisk"); p.say("brisk_canyon")
      p.speaker(nil); p.say("canyon_first")
    end,
    -- THE HOMESTEAD: the job's moment
    homestead = function(p)
      if p.flag("homestead") then return end
      p.lock()
      if not (p.easeShot and p.easeShot(nil, { yaw = 0, pitch = 22, dist = 150 }, 0.01, { "p1_mira", "p1_osker", "p1_zig" })) then p.camera({ yaw = 0, pitch = 42, dist = 150 }) end -- scenes2: the family at their homestead framed (a subject shot, not an orbit round Wes; p.cameraReset below ends it)
      p.speaker("mira"); p.say("mira_hello")
      p.speaker("osker"); p.say("osker_hello")
      p.speaker("brisk"); p.say("brisk_take")
      p.speaker(nil); p.say("zig_hides")
      p.speaker("mira"); p.say("mira_please")
      local c = p.ask("wes_choice", { "choice_take", "choice_leave" })
      p.speaker("player")
      if c == 1 then p.say("wes_take") else p.say("wes_leave") end
      p.say("wes_well")
      p.speaker("osker"); p.say("osker_well")
      p.speaker(nil); p.say("zig_gone")
      p.setFlag("homestead"); p.setFlag("hid")
      p.cameraReset()
      p.speaker("brisk"); p.say("brisk_doubt")
      p.unlock()
      local r = p.trainer("brisk")
      p.speaker("brisk")
      if r == "won" then p.say("brisk_beaten") else p.say("brisk_won") end
      p.setFlag("beat_brisk")
      p.speaker("mira"); p.say("mira_thanks")
      p.speaker(nil)
    end,
    talk_brisk_canyon = function(p)
      p.speaker("brisk")
      if p.flag("beat_brisk") then p.say("brisk_after"); return end
      p.say("brisk_canyon_again")
    end,
    zig = function(p) p.speaker(nil); p.say("zig_look") end,
    talk_mira = function(p)
      p.speaker("mira")
      if p.flag("hid") then p.say("mira_after") else p.say("mira_idle") end
    end,
    talk_osker = function(p)
      p.speaker("osker")
      if p.flag("hid") then p.say("osker_after") else p.say("osker_idle") end
    end,
    -- the old well at the homestead
    well = function(p)
      p.speaker(nil)
      if p.flag("hid") then p.say("well_after") else p.say("well_look") end
    end,
    -- the gang's hands (sparring; optional battles)
    talk_spar1 = function(p) spar(p, "spar1", "hand1") end,
    talk_spar2 = function(p) spar(p, "spar2", "hand2") end,
    talk_spar3 = function(p) spar(p, "spar3", "hand3") end,
    -- the cook in the lounge: a rest
    talk_cook = function(p)
      p.speaker("cook")
      p.say("cook_hello")
      if p.yesno("cook_rest") then p.heal(); p.say("cook_rested") end
    end,
    -- the lore spots (the journal page)
    board = function(p) p.speaker(nil); p.say("board_look"); p.setFlag("lore_board") end,
    ledger = function(p) p.speaker(nil); p.say("ledger_look"); p.setFlag("lore_ledger") end,
    photo = function(p) p.speaker(nil); p.say("photo_look"); p.setFlag("lore_photo") end,
    bunk = function(p) p.speaker(nil); p.say("bunk_look") end,
    -- the cage in the vault: THE THEFT (SCENE) - the chapter's last beat; the opening movie picks up at its 22nd second
    -- (the machine on Wes's arm, the smoke) and plays the escape and the explosion (p.prologueEnd -> Prologue.seekOpening)
    machine = function(p)
      if not p.flag("blown") then return end
      p.lock()
      p.speaker("player")
      p.say("wes_machine")
      p.speaker(nil)
      if not p.yesno("machine_ask") then p.say("machine_not_yet"); p.unlock(); return end
      p.proWalk(4, 24, 3)
      p.proFace(270)
      p.proCam({ x = -6, z = 24, yaw = 60, pitch = 56, dist = 84, secs = 1.0 })
      p.wait(0.6)
      p.say("machine_reach")
      -- the opening's own Wes (ken_c1, the machine room's own model) reaching through the bars: his clip 7 (by reference)
      p.proClip("ken_c1", 7, "S2_snatchroom_1", 1.6)
      p.setFlag("machine")
      p.setFlag("done")
      p.setVar("paint", "snagem_red")
      p.setQuest("done")
      p.proCam({ x = -4, z = 24, yaw = 60, pitch = 48, dist = 70, secs = 0.8 })
      p.say("machine_got")
      p.proShake(2.5, 1.0)
      p.say("machine_alarm")
      p.fade("out", 0.6)
      p.prologueEnd()
    end,
    -- (kept: a hand's line)
    store_guard = function(p)
      if p.flag("whisper") then return end
      p.speaker("grunt"); p.say("store_guard")
    end,
  },
}
