-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FIX-CORE 1 (the user's play reports on the vanilla port), installed with the room's natives after every round's
-- pieces (FieldScripts). Other fix-core 1 changes live in place (anchored "fixcore1" lines): field/FieldActor (the
-- characters' clip rate), field/FieldSummary17, follow/Follow, field/SaveRules43 + plus/PlusSaveRules +
-- ColoOptionsSettings (AUTOSAVE), battle/FixCore1 (the battle bugs).
--
-- 1. THE A PRESS TALKS ONLY FROM THE ROOM LOOP (user bug: Phenac's Cipher Peons - after one is beaten, the scene
--    after the battle started the SAME battle again, and Rui stopped following Wes).
--    FROM CODE: the game handles the A press inside native 31 (0x8012EBD4, the room loop's per-frame pass: the
--    press-A list -> 0x80116D30 -> the talk 0x8012C0B4), and a talk runs AT ONCE inside that pass (0x800F7434) -
--    the room loop is held until the talk ends. M1_out's loop (fn 7) tests, at its top and before it calls native 31
--    again, "1004 and not 2649" -> fn 26: the three peons run off and hide, native 126 (1, 1) turns Rui's follow back
--    on. The peon's talk (fn 22 / 23 / 24) itself has no beaten test: battle 27 / 532, the scene fn 47 (native 126
--    (1, 0): follow off), flags 1004 + 2514 / 2515, fn 44.
--    PORT: talks are separate threads and FieldEvents took A at any frame. Played (fixcore1 run p4, A pressed every
--    20 frames after the battle, as a player pages the lines): the talk thread ended, the next A - before the room
--    loop's next pass - talked to the same peon again: battle 27 a second time; its scene's 126 (1, 0) then came
--    after fn 26's 126 (1, 1): Rui's follow stayed off. Also field/Talk23 (one talk at a time) was not in the A
--    chain at all after a CONTINUE into a room whose door table was not loaded yet (Door23.install returned before
--    it) - it is installed here for every room.
--    FIX (the game's order): an A press starts a talk only while the room loop polls native 31 (FieldCutscene.
--    padOpen, the story60 rule the pad and the planes already follow) and only once the loop has polled native 31
--    again after the last talk / interaction thread ended.

--
-- 3. THE NEWS SOUND AFTER THE BROADCAST (user bug: at the Outskirt Stand the TV news sound kept playing after the
--    broadcast). S1_shop_1F's main (fn 4, flag 987 clear): local 5 = native 228; ... native 104 (28, 0, 127) -
--    song row 28 = me_news_song; native 182 (the bulletin); native 138 (28, 1000, 0, 255); native 104 (local 5, 0, 80).
--    FROM CODE: native 228 (0x801653C4) answers the music slot r13 - 0x5774 (the last song 104 / 138 put in the music
--    group 0x406 - the room's song at that point); native 138 (0x8016597C) fades the music group's current sound to 0
--    over its 2nd argument's milliseconds (0x80165C70 -> 0x80166670 -> 0x8016737C, a MusyX volume ramp, NOT a stop)
--    and waits them out (0x80165D0C), then hands its song / fade / volume to 0x80165A44 (104's body): the song is
--    already the slot's, so only its stored volume byte changes (& 0x7F). The next 104 then changes the slot's song:
--    the old one is faded in 50 ms and stopped (0x80166670 / 0x80166B18), the room's song starts at volume 80.
--    PORT: 228 and 138 were not handled (0): the last 104 asked for song row 0 (no row) and nothing replaced the
--    news. Now 228 answers the playing song's row, 138 ramps the music to 0 over its time and holds the thread that
--    long; 104 then brings the room's song back as before.
--
-- 4. THE WHITEOUT'S PLACE (user bug: a lost battle always warped to the Outskirt Stand; GAPS: "native 161's warp").
--    FROM CODE: the lost battle (0x8020DAD0 -> 0x80113FE8) goes to native 161's one-shot place when a script set
--    one before the battle, else to the RESTART PLACE = the state words 5 / 7 / 8 (floor, from, entry; field/Field22).
--    Besides the new game (2 / 1 / 1, the Outskirt Stand) and native 246 (Mt. Battle), the words are written by the
--    two SAVE paths: native 24's PC (0x8003842C -> 0x80038A0C) and native 235 (0x801C766C) both copy the current
--    floor's (floor, from, entry) - the transition record's +0x3C / +0x40 / +0x44 (0x8011418C) - into the words with
--    the field setters 0x80135B6C / 0x80135B4C / 0x80135B3C, then open the save (0x801D0748 (4, 2, 0)). So a
--    whiteout goes back to the room of the last PC SAVE, entered as Wes entered it then (a Pokemon Center's door).
--    PORT: the PC's SAVE (shop.save with the PC open, field/PcSave58 / FieldShop17) never wrote the words. Now it
--    sets them first (Field22.setRestart: the room's floor id, the floor Wes came from, the arrival entry).

local M = {}
M.ON = true
M.stats = { refusedLoop = 0, refusedAfterTalk = 0, ends = 0 }

-- the last talk / interaction thread's end, in native-31 polls of the room loop (every frame, after the VM ran)
function M.track(sc)
  local cut = sc and sc.cut
  if not cut then return end
  local th = sc.talk
  if th and th ~= sc.fc1Talk then sc.fc1Talk, sc.fc1EndN31 = th, nil end
  local lt = sc.fc1Talk
  if lt and lt.state == "done" and sc.fc1EndN31 == nil then
    sc.fc1EndN31 = cut.n31 or 0
    M.stats.ends = M.stats.ends + 1
  end
end

-- nil = an A press may start a talk now; else why not
function M.refuse(sc)
  local cut = sc and sc.cut
  if not (M.ON and cut) then return nil end
  local main = cut.mainTh
  if not main or main.state == "done" or cut.n31 == nil then return nil end -- a room with no loop (or before its first poll)
  if cut.padOpen and not cut:padOpen() then return "loop" end
  M.track(sc)
  if sc.fc1EndN31 ~= nil and (cut.n31 or 0) <= sc.fc1EndN31 then return "after talk" end
  return nil
end

-- wrap one FieldEvents class table (the field's events object can sit on a class table other than the one
-- `require` answers now: fixcore1 run p5 found field/Talk23 and follow/Follow on one table and the events object's
-- A chain on another - so the guard goes on both, and it carries Talk23's own rule)
function M.wrapPress(E)
  if type(E) ~= "table" or type(E.pressA) ~= "function" or rawget(E, "_fc1") then return end
  rawset(E, "_fc1", true)
  local oPress = E.pressA
  E.pressA = function(self, ...)
    if M.ON and not self.box and not self.phase and not self.choiceBox then
      local sc = self.f and self.f.scripts
      local th = sc and sc.talk
      if th and th.state ~= "done" then M.stats.refusedTalk = (M.stats.refusedTalk or 0) + 1; return true end -- Talk23's rule
      local why = sc and M.refuse(sc)
      if why then
        if why == "loop" then M.stats.refusedLoop = M.stats.refusedLoop + 1 else M.stats.refusedAfterTalk = M.stats.refusedAfterTalk + 1 end
        return true
      end
    end
    local r = oPress(self, ...)
    local sc = self.f and self.f.scripts
    if sc and sc.talk and sc.talk ~= sc.fc1Talk then sc.fc1Talk, sc.fc1EndN31 = sc.talk, nil end
    return r
  end
end

function M.installPress(ev)
  M.wrapPress(require("src.colosseum.field.FieldEvents"))
  if ev then M.wrapPress(getmetatable(ev)) end
end

function M.install(scripts, t)
  pcall(function() require("src.colosseum.field.Talk23").install() end) -- one message window, one talk at a time (every room)
  pcall(M.installPress, scripts and scripts.f and scripts.f.events)
  if scripts and not rawget(scripts, "_fc1") then
    rawset(scripts, "_fc1", true)
    local oUpdate = scripts.update
    scripts.update = function(self, ...)
      local r = oUpdate(self, ...)
      pcall(M.track, self)
      local dt1 = ...
      pcall(function() require("src.colosseum.field.SnagList1").tick(self.f, dt1) end) -- fixcore2: the dex record of what is owned
      return r
    end
  end
  pcall(function() require("src.colosseum.battle.FixCore1").install() end)
  if t then pcall(M.installSound, t) end
  pcall(function() require("src.colosseum.field.SnagList1").install() end) -- fixcore2: the Snag List's met flags
  if t then pcall(function() require("src.colosseum.models.SetHide114").install(scripts, t) end) end -- fixcore2: native 114 on a set with no animation (the construction lot's GEAR, models/SetHide114)
  pcall(function() require("src.colosseum.field.ItemAsk208").install(scripts, t) end) -- cpitemuse1: native 208 = a spot that wants an item opens the bag on KEY ITEMS (the windmill's GEAR; field/ItemAsk208)
  pcall(function() require("src.colosseum.render.gfx.GfxGuardFc1").install() end) -- 9. NEXT GEN on OpenGL ES: no normal-based pass over an unwritten normal target
  if scripts then pcall(M.installPcSave, scripts) end
end

M.N_SONG_SLOT, M.N_SONG_FADE = 228, 138
local function num(v) return type(v) == "number" and v or 0 end
function M.installSound(t)
  local H = require("src.colosseum.ScriptNatives").HANDLED
  local function Mu() return require("src.colosseum.ColosseumMusic") end
  if not t[M.N_SONG_SLOT] then
    t[M.N_SONG_SLOT] = function()
      if not M.ON then return 0 end
      local id = Mu().currentId
      if id == nil then local S14 = package.loaded["src.colosseum.field.FieldSound14"]; id = S14 and S14.lastMusic end
      M.stats.slot = (M.stats.slot or 0) + 1
      return id or 0
    end
    H[M.N_SONG_SLOT] = true
  end
  if not t[M.N_SONG_FADE] then
    t[M.N_SONG_FADE] = function(_, th, a)
      if not M.ON then return 0 end
      local ms = num(a[3])
      pcall(Mu().volume, 0, ms)
      M.stats.fades = (M.stats.fades or 0) + 1
      local frames = math.floor(ms * 60 / 1000 + 0.5)
      if th and frames > 0 then th.wait, th.state = frames, "wait" end
      return 1
    end
    H[M.N_SONG_FADE] = true
  end
end

-- 4. the PC's SAVE sets the restart place to this room (0x80038A0C / native 235)
function M.restartHere(scripts)
  local f = scripts and scripts.f
  local rid = f and f.rec and f.rec.field and f.rec.field.rid
  if not rid then return false end
  local entry = require("src.colosseum.field.Arrive32").entry(f)
  require("src.colosseum.field.Field22").setRestart(scripts, rid, f.prevRid or rid, entry)
  M.stats.restarts = (M.stats.restarts or 0) + 1
  M.lastRestart = { floor = rid, from = f.prevRid or rid, entry = entry, room = f.rec.archive }
  return true
end

function M.installPcSave(scripts)
  local shop = scripts.shop
  if not shop or rawget(shop, "_fc1") then return end
  rawset(shop, "_fc1", true)
  local oSave = shop.save
  shop.save = function(self, ...)
    if M.ON and self.ui and self.ui.kind == "pc" then pcall(M.restartHere, (scripts.f and scripts.f.scripts) or scripts) end -- (the room's current scripts)
    return oSave(self, ...)
  end
end

return M
