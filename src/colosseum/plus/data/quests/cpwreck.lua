-- COLOSSEUM+ CPLUS-CREDITS-1 (cpcred1, user 2026-12-26): main quest "THE AERIE WRECK" - the crash site of the floating lab
-- from the opening cinematic, before the disc's credits (docs/colosseum/COLOSSEUM_PLUS.md 8 "cpcred1: the crash site").
-- MEW and MEWTWO broke out before the AERIE fell (the user: "they escaped"), so they are not in the wreck: the Collector holds
-- MEW (LQ17, his crawler), Captain VANE hunts MEWTWO in the GLASS LABYRINTH (LQ18). The wreck holds the AERIE's RECORDS,
-- and the backers' SALVAGE CREW is digging them out. Two KEY ITEMS (plus/legends/LegendKeys' item pattern):
--   the AERIE TRACKING LOG (+ row 0x7E7C, `cpwreck.key`): the tag the lab put on MEW, still beaming - it points at the
--     Collector's crawler. Pre-credits it is E13's gate (quests/e13.lua OFFER_EARLY): no log, no crawler.
--   the PSI TRACE (+ row 0x7E7E, `cpwreck2.key`, quests/cpwreck2.lua): MEWTWO's recorded mind-print from the core, behind the
--     jammed CORE BULKHEAD; it answers only once the Collector is beaten (LQ17 done) - the labyrinth's way (E14's pre-credits gate).
-- WHEN THE GAME TELLS THE PLAYER (the doc's reasoning): the moment E13 used to open - Mt. Battle's story done (disc 1071),
-- HM02 STRENGTH (the second gym, RIVET), two badges. Then the offer lands (journal + the world-map marker on the crash site,
-- R1's CRASH ROAD MOUTH opens; before that its barrier holds and the sign says the road is closed for a salvage op).
-- Order: tell -> R15 -> the ruins -> THE TORN HALL (crew, FOREMAN ODELL) -> the log -> E13 / LQ17 MEW -> the bulkhead -> the
-- trace -> E14 / LQ18 MEWTWO -> Realgam. After the credits the wreck stays open (old saves: optional; E13 / E14 keep their
-- old post-game gates).
local EARLY = { all = { { credits = false }, { discFlag = 1071 }, { flag = "hm_strength.done" }, { badges = 2 } } }
local OPEN = { any = { EARLY, { credits = true }, { flag = "cpwreck.asked" } } }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end -- (data files run sandboxed: no require)
-- cpwreck2: a SceneCam scene (plus/scene/SceneCam via the script api), or its lines alone where the api has no camera
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
return {
  kind = "quest",
  id = "cpwreck",
  title = "The Aerie Wreck",
  type = "main",
  chapter = "W",
  offer = OPEN,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:aerie_ruins", x = 0, z = -250, label = "cpwreck.where" },
  legendKey = { item = "aerie_log", row = 0x7E7C, quest = "cpwreck", keep = { "e13.boarded", "lq17.done" } },
  flags = { "asked", "hall_scene", "beat_odell", "key", "done",
    "lab_scene", "cell", "power", "quarters_scene", "bulk_open", "core_scene", "cpl1", "cpl2", "beat_sorrel", "terminal_scene", "bulk_scene", "trace_scene" }, -- cpwreck2
  speakers = { odell = { name = "odell_name", npc = "cpw_odell" }, rui = { name = "rui_name" }, sorrel = { name = "sorrel_name", npc = "cpw_sorrel" } }, -- cpwreck2: + SORREL
  steps = {
    { id = "road", text = "step_road", flag = "asked", where = { room = "plus:road_r15", x = 0, z = 3400 } },
    { id = "crew", text = "step_crew", flag = "beat_odell", where = { room = "plus:aerie_hall", x = 100, z = -70 } }, -- cpwround1: the round rooms' new spots (crew / log / bulk / trace)
    { id = "power", text = "step_power", flag = "power", where = { room = "plus:aerie_lab", x = -110, z = -170 } }, -- cpwreck2: the lab wing's relay
    { id = "log", text = "step_log", flag = "key", where = { room = "plus:aerie_hall", x = 113, z = -110 } },
    { id = "bulk", text = "step_bulk", flag = "bulk_open", where = { room = "plus:aerie_hall", x = 0, z = -205 } }, -- cpwreck2
    { id = "trace", text = "step_trace", flag = "done", where = { room = "plus:aerie_core", x = 100, z = -180 } },
  },
  -- (the road's mouth on R1, the camp and the ruins' east track live in quests/r15.lua: a roadMark beside a legendKey would
  -- get the key's HAVE condition - the road would wait for the log it leads to)
  scripts = {
    -- cpwreck2: the hall's arrival is a SceneCam scene (the burst tube row, Rui, the crew, the foreman, the jammed bulkhead)
    hall_scene = function(p)
      if p.flag("hall_scene") then return end
      if not p.flag("asked") then p.setFlag("asked") end
      if p.quest() ~= "active" and p.quest() ~= "done" then p.setQuest("active") end
      scene(p, "hall_scene", {
        { on = { "cpw_hall_dais1", "cpw_hall_dais2" }, frame = "wide", secs = 2.0 },
        { on = { "player", "rui" }, frame = "two", say = "hall_rui", who = "rui" },
        { on = { "cpw_imra", "cpw_bask", "cpw_lenn" }, frame = "wide", say = "hall_see" },
        { on = "cpw_odell", frame = "medium", secs = 1.4, say = "hall_odell", who = "odell" },
        { on = "cpw_bulkhead", frame = "medium", say = "hall_bulk" },
      }, { skip = true })
    end,
    lab_in = function(p)
      scene(p, "lab_scene", {
        { on = { "cpw_lab_dais1", "cpw_lab_dais2" }, frame = "wide", secs = 1.8 },
        { on = "cpw_cell", frame = "medium", say = "lab_cell" },
        { on = "cpw_relay", frame = "medium", say = "lab_relay" },
        { on = { "player", "rui" }, frame = "two", say = "lab_rui", who = "rui" },
      }, { skip = true })
    end,
    cell = function(p)
      p.speaker(nil)
      if p.flag("cell") then p.say("cell_on_already"); return end
      p.setFlag("cell")
      sound(p, 0x41)
      if p.shot then p.shot({ on = "cpw_cell", frame = "medium", secs = 1.2 }) end
      p.say("cell_on")
    end,
    quarters_in = function(p)
      scene(p, "quarters_scene", {
        { on = { "cpw_q_bunk1", "cpw_q_lock2" }, frame = "wide", secs = 1.6 },
        { on = { "cpw_q_crate1", "cpw_q_crate3" }, frame = "medium", say = "quarters_block" },
        { on = { "player", "rui" }, frame = "two", say = "quarters_rui", who = "rui" },
      }, { skip = true })
    end,
    core_in = function(p)
      scene(p, "core_scene", {
        { on = "cpw_core_cradle", frame = "high", secs = 2.2 },
        { on = "cpw_core_gate", frame = "medium", say = "core_gate_see" },
        { on = { "cpw_core_cpl1", "cpw_core_cpl2" }, frame = "wide", say = "core_couplers" },
        { on = "cpw_sorrel", frame = "medium", say = "core_sorrel_see", who = "sorrel" },
        { on = { "player", "rui" }, frame = "two", say = "core_rui", who = "rui" },
      }, { skip = true })
    end,
    talk_sorrel = function(p)
      p.speaker("sorrel")
      if p.flag("beat_sorrel") then p.say("sorrel_after_talk"); return end
      p.say("sorrel_intro")
      local r = p.trainer("cpwreck.sorrel")
      if r ~= "won" then return end
      p.setFlag("beat_sorrel")
      p.speaker("sorrel"); p.say("sorrel_beaten")
    end,
    -- the PSI TRACE itself is cpwreck2.take (a quest sets only its own flags); this closes THE AERIE WRECK right after it
    -- (the recorder's walk-in box: its `when` turns true while Wes still stands there)
    trace_done = function(p)
      if p.flag("done") or not p.flag("cpwreck2.key") then return end
      scene(p, "trace_scene", { { on = { "player", "rui" }, frame = "two", say = "trace_rui", who = "rui" } }, { skip = false })
      p.setFlag("done"); if p.quest() ~= "done" then p.setQuest("done") end
    end,
    talk_odell = function(p)
      p.speaker("odell")
      if p.flag("beat_odell") then p.say("odell_after_talk"); return end
      p.say("odell_intro")
      local r = p.trainer("cpwreck.odell")
      if r ~= "won" then return end
      p.setFlag("beat_odell")
      p.speaker("odell"); p.say("odell_beaten")
    end,
    terminal = function(p)
      if p.flag("key") then return end
      p.speaker(nil)
      if not p.flag("beat_odell") then p.say("terminal_locked"); return end
      if not p.flag("power") then p.say("terminal_dark"); return end -- cpwreck2: the feed runs from the lab wing's relay
      p.setFlag("key")   -- THE AERIE TRACKING LOG (E13's pre-credits gate)
      scene(p, "terminal_scene", { -- cpwreck2: SceneCam
        { on = "cpw_hall_console", frame = "close", push = 0.6, say = "terminal_read" },
        { on = "cpw_hall_console", frame = "medium", secs = 0.8, say = "got_log" },
        { on = { "player", "rui" }, frame = "two", say = "log_rui", who = "rui" },
      }, { skip = false })
      sound(p, 0x3CA)
    end,
    bulkhead = function(p)
      if p.flag("cpwreck2.key") or p.flag("bulk_open") then return end
      p.speaker(nil)
      if not p.flag("key") then p.say("bulkhead_first"); return end
      if not p.flag("lq17.done") then p.say("bulkhead_jammed"); return end
      p.setFlag("bulk_open")   -- cpwreck2: the bulkhead opens; the PSI TRACE waits in the reactor core (core_trace)
      sound(p, 0x44)
      scene(p, "bulk_scene", {
        { on = "cpw_bulkhead", frame = "medium", shake = 1.0, say = "bulkhead_open" },
        { on = "to_aerie_core", frame = "low", secs = 1.4 },
        { on = { "player", "rui" }, frame = "two", say = "bulk_rui", who = "rui" },
      }, { skip = false })
    end,
  },
}
