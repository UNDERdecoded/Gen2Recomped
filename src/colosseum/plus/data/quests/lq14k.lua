-- COLOSSEUM+ DEOXYS round 1 (user 2026-12-18: "Deoxys should have a moon map where he is encountered with a trip there by
-- rocket at a space station taken over by the enemies and then you take it back ..."): the KEY QUEST of LQ14 The Fallen
-- Star - "Retake the Range" -> the LAUNCH KEY (key item, + row 0x7E3E = 0x7E30 + 14, plus/legends/LegendKeys).
-- THE STARFALL RANGE: Orre's small launch site on the flats across R3 from Watchtower Mesa (its tracking runs through the
-- I6 relay station's dishes; R13 The Star Trail will leave the mesa for Starfall Basin, where the fragment fell). MARRICK's
-- crew - SABLE's old commander and the Cipher remnant's signals men, the Collector's people - have TAKEN IT OVER to fly to
-- the old survey lab on the MOON, where they hold DEOXYS. Its flight director NOEMI ODA (new) waits outside her own gate.
-- A STATION TAKEOVER (the user's dark-lab rule: a difficult takeover that needs LIGHT and RADIANT POKeMON):
--   the RANGE YARD (crewman TALLIS) -> the SECURITY LOBBY (the crew sealed the ops wing with an UMBRAL FILM - concentrate
--   from the Umbral Works - a LIGHT POKeMON burns it; CREW BRISA / OTTO; the staff first-aid) -> the PROPELLANT HALL
--   (the crew's darkness has burst out of their injector tank over its wheel: a RADIANT POKeMON purges it; then THE FEED
--   LINES: three wheels, the fuel and the oxidizer to the main feed with the injector shut; FUEL TECH RASK) -> MISSION
--   CONTROL (LIEUTENANT ODILE HARKE, a double with two Shadows; the FLIGHT CONSOLE sealed in darkness - a LIGHT POKeMON's
--   glow takes the range back: every darkness line on the site turns gold) -> ODA hands Wes the LAUNCH KEY.
-- Gate: the credits + LQ13 (E8 Star Watch: JIRACHI snagged). LQ13 is built (LEGENDS r14, quests/lq13.lua): it sets
-- `lq13.snagged` / `lq13.done` by play (DEOXYS r1's play had set it as a logged fixture). Road content in ROAD units (x across, z along R3).
local GATE = { all = { { credits = true }, { any = { { flag = "lq13.snagged" }, { flag = "lq13.done" } } } } }
local ASKED = { flag = "lq14k.asked" }
-- the propellant hall's network (P2 THE FEED LINES): a = FUEL valve (0 DUMP: into the crew's tank / 1 MAIN), b = OXIDIZER
-- valve (0 VENT / 1 MAIN), c = the crew's INJECTOR (0 SHUT / 1 OPEN: their darkness rides the main feed)
local function feedOf(a, b, c)
  if c == 1 and (a == 1 or b == 1) then return "tainted" end
  if a == 1 and b == 1 then return "fed" end
  if a == 1 then return "lean" end
  if b == 1 then return "rich" end
  return "dry"
end
local START = { a = 0, b = 1, c = 1 } -- the crew's setting: the oxidizer to the main feed with their concentrate in it
local NAMES = { a = { "dump", "main" }, b = { "vent", "main" }, c = { "shut", "open" } }
local function wheel(p, k)
  p.speaker(nil)
  if p.var("a") == nil then p.setVar("a", START.a); p.setVar("b", START.b); p.setVar("c", START.c) end
  if p.flag("fed") then p.say("wheel_locked"); return end
  if k == "c" and not p.flag("purged") then p.say("wheel_c_dark"); return end
  local pos = p.var(k) or START[k]
  p.say("wheel_look_" .. k)
  p.say("wheel_pos_" .. k .. "_" .. NAMES[k][pos + 1])
  if not p.yesno("wheel_ask") then return end
  pos = 1 - pos
  p.setVar(k, pos)
  local feed = feedOf(p.var("a"), p.var("b"), p.var("c"))
  p.setVar("feed", feed)
  p.say("wheel_turned_" .. k .. "_" .. NAMES[k][pos + 1])
  p.wait(0.6)
  p.say("feed_" .. feed)
  if feed == "fed" then p.setFlag("fed"); p.wait(0.5); p.say("fed_lock") end
end
return {
  kind = "quest",
  id = "lq14k",
  title = "Retake the Range",
  type = "main",
  legendKeyOf = "lq14",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r3", x = -262, z = 12030, label = "lq14k.where" },
  giver = "oda",
  flags = { "asked", "seen_yard", "seen_lobby", "film", "purged", "fed", "seen_fuel", "seen_control", "beat_harke", "takeover",
    "key", "rested", "rui_film", "rui_purge", "migrated" },
  speakers = {
    oda = { name = "oda_name", npc = "lq14k_oda" },
    oda_ctl = { name = "oda_name", npc = "lq14k_oda_ctl" },
    harke = { name = "harke_name", npc = "lq14k_harke" },
    rui = { name = "rui_name" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:road_r3", x = -262, z = 12030 } },
    { id = "yard", text = "step_yard", flag = "seen_lobby", where = { room = "plus:lq14_yard", x = -90, z = -166 } },
    { id = "film", text = "step_film", flag = "film", where = { room = "plus:lq14_lobby", x = 0, z = -206 } },
    { id = "purge", text = "step_purge", flag = "purged", where = { room = "plus:lq14_fuel", x = 110, z = -150 } },
    { id = "feed", text = "step_feed", flag = "fed", where = { room = "plus:lq14_fuel", x = 0, z = 120 } },
    { id = "harke", text = "step_harke", flag = "beat_harke", where = { room = "plus:lq14_control", x = 0, z = -150 } },
    { id = "takeover", text = "step_takeover", flag = "takeover", where = { room = "plus:lq14_control", x = 0, z = -168 } --[[ cpmap6: was -196, inside the console: 4 u past what the reach check allows ]] },
    { id = "key", text = "step_key", flag = "key", where = { room = "plus:lq14_control", x = -100, z = -120 } },
  },
  -- THE TURN-OFF on R3: the range's SERVICE ROAD (legends/LegendRoad roadMark + newDoor; LegendEntries reserves
  -- "lq14k:to_lq14_yard" on R3 after I6's). On the rider's RIGHT (x < 0), across the road from Watchtower Mesa, 560 u past
  -- the mesa trail. Disc pieces BY REFERENCE stood on the land: road gate posts / barrier (originals), the Cipher lab's
  -- truck and pipe posts, lamps, a neon arrow, the tracking dish (original, LEGENDS r10).
  roadMark = {
    room = "plus:road_r3", door = "to_lq14_yard", open = ASKED,
    newDoor = { x = -340, y = 0, z = 12000, r = 14, h = 4000, to = { room = "plus:lq14_yard", entry = 1 } },
    newEntry = { at = { -250, 0, 12000, 90 }, backDoor = { room = "plus:lq14_yard", door = "yard_out" } },
    decor = {
      { "original.road_gate_post", -300, 11964, 90, 1.0 }, { "original.road_gate_post", -300, 12036, 90, 1.0 },
      { "cipher_lab.pipe_post_a", -330, 11940, 0, 1.0 }, { "cipher_lab.pipe_post_b", -330, 12060, 0, 1.0 },
      { "lights.street_lamp", -286, 11940, 90, 1.0 }, { "lights.street_lamp", -286, 12060, 90, 1.0 },
      { "signage.neon_arrow", -296, 11920, 90, 0.8 }, { "cipher_lab.cipher_truck", -390, 11860, 20, 0.7 },
      { "desert.rock_ledge", -380, 11890, 0, 1.2 }, { "desert.rock_ledge", -380, 12130, 180, 1.2 },
      { "legends.relay_dish", -440, 12080, 60, 1.6 }, { "legends.relay_rack", -248, 11990, 270, 0.7 },
      { "original3.signpost_old", -240, 12064, 60, 1.2 },
    },
    sand = { { -300, 12000, 300 } },
    gate = { id = "lq14k_service_gate", piece = "original.road_barrier", x = -300, y = 0, z = 12000, f = 90, w = 48, d = 8, scale = 1.0,
      block = { x = -300, z0 = 11940, z1 = 12060, depth = 40 } },
    trigger = { id = "lq14k_service_line", x = -282, z = 12000, w = 14, d = 40, script = "lq14k.gate_closed" },
  },
  -- NOEMI ODA by the service road (road units, joined to ROAD's room at load: legends/LegendKeys roadAdd)
  roadAdds = {
    room = "plus:road_r3",
    npcs = {
      { id = "lq14k_oda", char = 31, x = -262, y = 18, z = 12030, f = 270, talk = "lq14k.talk_oda", name = "lq14k.oda_name",
        when = { all = { GATE, { flag = "lq14k.takeover", is = false } } } },
    },
  },
  scripts = {
    talk_oda = function(p)
      p.speaker("oda")
      if p.flag("takeover") then p.say("oda_go_control"); return end
      if p.flag("asked") then p.say("oda_wait"); return end
      p.say("oda_intro")
      if not p.yesno("oda_will") then p.say("oda_later"); return end
      p.setFlag("asked"); p.setQuest("active")
      p.say("oda_go")
      p.speaker("rui"); p.say("rui_range")
    end,
    gate_closed = function(p) if not p.flag("asked") then p.speaker(nil); p.say("gate_locked") end end,
    yard = function(p)
      if p.flag("seen_yard") then return end
      p.setFlag("seen_yard")
      -- deoxys2 (cutscene): the arrival - a sweep over the yard from the gate to the SKYLARK on its pad, then the ops door
      p.lock()
      p.sceneBars(true)
      p.sceneCam({ eye = { -40, 40, 260 }, at = { 0, 30, 150 } })
      p.sceneCam({ eye = { -150, 90, 120 }, at = { 100, 90, -174 }, secs = 3.4 })
      p.wait(3.4)
      p.sceneTitle("title_range", 3.4)
      p.speaker(nil); p.say("yard_first")
      p.sceneCam({ eye = { 20, 50, 0 }, at = { -90, 24, -200 }, secs = 2.4 })
      p.wait(2.4)
      p.sceneEnd(0.8); p.wait(0.8)
      p.sceneBars(false)
      p.unlock()
    end,
    lobby = function(p)
      if p.flag("seen_lobby") then return end
      p.setFlag("seen_lobby")
      -- deoxys2 (cutscene): MARRICK's crew revealed - the two crew at the sealed corridor turn, the "!" marks
      p.lock()
      p.sceneBars(true)
      p.sceneCam({ eye = { 40, 46, 130 }, at = { 20, 22, -100 }, secs = 1.6 })
      p.wait(1.6)
      p.speaker(nil); p.say("lobby_first")
      p.alert("lq14k_brisa"); p.wait(0.5); p.alert("lq14k_otto"); p.wait(0.9)
      p.speaker("rui"); p.say("rui_lobby")
      p.sceneEnd(0.7); p.wait(0.7)
      p.sceneBars(false)
      p.unlock()
    end,
    rocket = function(p) p.speaker(nil); p.say(p.flag("takeover") and "rocket_ready" or "rocket_look") end,
    -- the staff first-aid cabinet in the lobby: the last free rest before the launch
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    -- P1 THE UMBRAL FILM over the ops wing (a LIGHT or RADIANT POKeMON's glow burns it away)
    film = function(p)
      p.speaker(nil)
      if p.flag("film") then return end
      p.say("film_look")
      local L = p.light()
      if L.light < 1 then
        p.say("film_no_light")
        if not p.flag("rui_film") then p.setFlag("rui_film"); p.speaker("rui"); p.say("rui_film") end
        return
      end
      if not p.yesno("film_ask", { mon = L.stepName }) then return end
      p.say("film_glow", { mon = L.stepName })
      p.setFlag("film")
      p.wait(1.2)
      p.say("film_done")
    end,
    film_plaque = function(p) p.speaker(nil); p.say(p.flag("film") and "film_plaque_after" or "film_plaque") end,
    fuel = function(p)
      if p.var("a") == nil then p.setVar("a", START.a); p.setVar("b", START.b); p.setVar("c", START.c); p.setVar("feed", feedOf(START.a, START.b, START.c)) end
      if p.flag("seen_fuel") then return end
      p.setFlag("seen_fuel"); p.speaker(nil); p.say("fuel_first")
    end,
    -- P3 THE RADIANT PURGE: the crew's INJECTOR TANK burst; its darkness hangs over the injector wheel
    purge = function(p)
      p.speaker(nil)
      if p.flag("purged") then p.say("purge_after"); return end
      p.say("purge_look")
      local L = p.light()
      if L.radiant < 1 then
        p.say(L.light >= 1 and "purge_light_only" or "purge_no_light")
        if not p.flag("rui_purge") then p.setFlag("rui_purge"); p.speaker("rui"); p.say("rui_purge") end
        return
      end
      if not p.yesno("purge_ask", { mon = L.radiantName }) then return end
      p.say("purge_glow", { mon = L.radiantName })
      p.setFlag("purged")
      p.wait(1.6)
      p.say("purge_done")
    end,
    cloud = function(p) if not p.flag("purged") then p.speaker(nil); p.say("cloud_line") end end,
    -- P2 THE FEED LINES: three wheels on the south catwalk
    wheel_a = function(p) wheel(p, "a") end,
    wheel_b = function(p) wheel(p, "b") end,
    wheel_c = function(p) wheel(p, "c") end,
    board = function(p) p.speaker(nil); p.say("board") end,
    control = function(p)
      if p.flag("seen_control") then return end
      p.setFlag("seen_control"); p.speaker(nil); p.say("control_first")
    end,
    -- the control room's door before the feed is right: the crew left it locked on the feed board's interlock
    interlock = function(p) if not p.flag("fed") then p.speaker(nil); p.say("interlock") end end,
    -- LIEUTENANT ODILE HARKE at the flight director's desk (a double: two Shadows)
    talk_harke = function(p)
      p.speaker("harke")
      if p.flag("beat_harke") then return end
      p.alert("lq14k_harke") -- deoxys2: the "!" before her line
      p.say("harke_intro")
      local r = p.trainer("harke")
      if r ~= "won" then return end
      p.setFlag("beat_harke")
      p.speaker("harke"); p.say("harke_beaten")
      p.speaker(nil); p.say("harke_gone")
    end,
    -- THE TAKEOVER at the FLIGHT CONSOLE: sealed in darkness - a LIGHT POKeMON's glow takes the range back
    takeover = function(p)
      p.speaker(nil)
      if p.flag("takeover") then p.say("console_after"); return end
      p.say("console_look")
      if not p.flag("beat_harke") then p.say("console_guarded"); return end
      local L = p.light()
      if L.light < 1 then p.say("console_need_light"); return end
      if not p.yesno("console_ask", { mon = L.stepName }) then return end
      p.lock()
      p.sceneBars(true)
      p.say("console_glow", { mon = L.stepName })
      p.setFlag("takeover")
      p.sound(0x3CA)
      -- deoxys2 (cutscene): THE TAKEOVER - the camera lifts off the console to the tracking screen as it comes clean
      p.sceneCam({ eye = { 0, 70, -40 }, at = { 0, 52, -198 }, secs = 2.4 })
      p.wait(2.6)
      p.say("console_done")
      p.sceneEnd(0.8); p.wait(0.8)
      p.sceneBars(false)
      p.unlock()
    end,
    -- ODA back at her desk: the LAUNCH KEY, a rest, the countdown's word
    talk_oda_ctl = function(p)
      p.speaker("oda_ctl")
      if p.flag("key") then
        p.say("oda_ctl_again")
        if p.yesno("oda_rest_ask") then p.heal(); p.say("oda_rested") end
        return
      end
      p.say("oda_back")
      p.setFlag("key")
      p.say("key_got")
      p.setQuest("done")
      p.speaker("oda_ctl"); p.say("oda_key")
      p.heal(); p.setFlag("rested")
      p.say("oda_rest")
      p.speaker("rui"); p.say("rui_key")
    end,
  },
}
