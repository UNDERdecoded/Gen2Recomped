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
  where = { room = "plus:p1_bunks", x = -66, z = 74, label = "p1.where" },
  giver = "jory",
  flags = { "optin", "intro", "asked", "met_brisk", "canyon", "homestead", "hid", "beat_brisk", "reported", "whisper", "machine", "done",
    "spar1", "spar2", "spar3", "lore_board", "lore_ledger", "lore_photo" },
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
    { id = "boss", text = "step_boss", flag = "asked", where = { room = "plus:p1_lounge", x = 96, z = -26 } },
    { id = "yard", text = "step_yard", flag = "canyon", where = { room = "plus:p1_yard", x = -36, z = 240 } },
    { id = "home", text = "step_home", flag = "homestead", where = { room = "plus:p1_canyon", x = 0, z = -220 } },
    { id = "brisk", text = "step_brisk", flag = "beat_brisk", where = { room = "plus:p1_canyon", x = 0, z = -150 } },
    { id = "report", text = "step_report", flag = "reported", where = { room = "plus:p1_lounge", x = 96, z = -26 } },
    { id = "machine", text = "step_machine", flag = "machine", where = { room = "plus:p1_lounge", x = 96, z = -18 } },
  },
  scripts = {
    -- the chapter's first scene (plus/prologue/Prologue starts it on the first frame in the bunk room)
    intro = function(p)
      p.lock()
      p.prologueCard({ "card_1", "card_2", "card_3" })
      p.wait(3.4)
      p.setFlag("intro")
      p.setQuest("active")
      p.speaker("jory")
      p.face("p1_jory", "player")
      p.say("jory_wake")
      p.speaker("player")
      p.say("wes_wake")
      p.speaker("jory")
      p.say("jory_boss")
      p.speaker(nil)
      p.unlock()
    end,
    talk_jory = function(p)
      p.speaker("jory")
      p.face("p1_jory", "player")
      if p.flag("reported") then
        if not p.flag("whisper") then
          p.say("jory_whisper")
          p.setFlag("whisper")
        else p.say("jory_whisper_again") end
        return
      end
      if p.flag("asked") then p.say("jory_job"); return end
      p.say("jory_boss_again")
    end,
    -- GONZAP in the lounge: the job, then the report
    talk_gonzap = function(p)
      p.speaker("gonzap")
      p.face("p1_gonzap", "player")
      if p.flag("reported") then p.say("gonzap_after"); return end
      if p.flag("beat_brisk") then
        p.say("gonzap_report")
        p.speaker("player"); p.say("wes_report")
        p.speaker("gonzap"); p.say("gonzap_dismiss")
        p.setFlag("reported")
        p.speaker(nil); p.say("report_after")
        return
      end
      if p.flag("asked") then p.say("gonzap_go"); return end
      p.say("gonzap_job")
      p.speaker("player"); p.say("wes_job")
      p.speaker("gonzap"); p.say("gonzap_brisk")
      p.setFlag("asked")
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
      p.camera({ yaw = 0, pitch = 42, dist = 150 })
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
    -- the crate under the banner (the report's night): the SNAG MACHINE. The last beat - the disc's opening follows.
    machine = function(p)
      if not p.flag("whisper") then p.speaker(nil); p.say("machine_locked"); return end
      p.lock()
      p.speaker(nil)
      p.say("machine_look")
      p.speaker("player")
      p.say("wes_machine")
      p.speaker(nil)
      if not p.yesno("machine_ask") then p.say("machine_not_yet"); p.unlock(); return end
      p.setFlag("machine")
      p.setFlag("done")
      p.setVar("paint", "snagem_red")
      p.setQuest("done")
      p.say("machine_reach")
      p.fade("out", 1.2)
      p.prologueEnd()
    end,
    -- (kept: a hand's line)
    store_guard = function(p)
      if p.flag("whisper") then return end
      p.speaker("grunt"); p.say("store_guard")
    end,
  },
}
