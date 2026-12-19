-- COLOSSEUM+ DISC HUNT round 1 (user 2026-12-17: "use things like the UFO, the SLIDERS and TUNNELS from REALGAM TOWER and
-- its assets etc to create NEW AREAS and NEW QUESTS"): the SIDE QUEST "The Annex Line" and its area, THE GLASS ANNEX
-- (COLOSSEUM_PLUS.md 9 #33, chapter I6b). Original story; disc characters by reference, new villains.
--
-- The story: before Realgam opened, Cipher's research team tested its machines in an ANNEX out on the eastern mesa,
-- built of Realgam's white domes and glass tubes and supplied by the Under's UFO on a route of its own. TALLO, an Under
-- UFO mechanic (new; a disc worker row by reference), knows the route but has no disk: a Cipher COURIER still carries the
-- A-DISK (key item, + row 0x7E60 through plus/legends/LegendKeys' pattern; polish6: was the ANNEX DISK). Slotted into the
-- Under's own disk reader, it sends the Under's own UFO saucer (polish6: the story's ride - plus/dischunt/DiskUfo, the
-- saucer row 16 and its hover clip, Ride9's rider rule) to the ANNEX LANDING, where Wes passes the GUARD,
-- crosses the SLIDER HALL (moving walkways - the west slider runs the wrong way until an ELECTRIC-type POKeMON charges
-- its generator; TYPE PUZZLE), rides the glass TUBE LIFT (Realgam Tower's capsule set) up to the ANNEX LAB, beats the
-- ANALYST and DIRECTOR ORMAND, and shuts the lab's calibration rig down. Reward: TM24 THUNDERBOLT and two FULL RESTOREs
-- (the disc's item rows 312 / 19, by reference); the UFO line stays open both ways.
-- GATE: the Under's lab chain (disc flag 1101, read only) + three circuit badges - the same point as LQ02 / LQ03.
-- The rides: the scripts only set the vars dh1.ufo / dh1.tube and wait; plus/dischunt/DiscSets plays the sets.
local GATE = { all = { { discFlag = 1101 }, { badges = 3 } } }
-- the director beaten: the rig shut down, the reward (TM24 THUNDERBOLT = disc row 312, FULL RESTORE = 19)
local function reward(p)
  p.speaker("ormand")
  p.say("ormand_after")
  p.speaker(nil)
  p.say("rig_off")
  p.giveItem(312, 1)
  p.giveItem(19, 2)
  p.setFlag("done")
  p.setQuest("done")
end
return {
  kind = "quest",
  id = "dh1",
  title = "The Annex Line",
  type = "side",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M4_out", x = -60, z = -96, label = "dh1.where" },
  giver = "tallo",
  flags = { "asked", "key", "rode", "belt_power", "lab", "done", "migrated", "adisk" },
  vars = { "ufo", "tube", "disk", "home" }, -- polish6: disk = the A-DISK is in the Under's reader, home = the saucer at its centre station
  speakers = { tallo = { name = "tallo_name", npc = "dh1_tallo" }, ormand = { name = "ormand_name", npc = "dh1_ormand" } },
  -- the A-DISK (polish6: was the ANNEX DISK - same row, same flag, so every save that had it has the A-DISK; DiskUfo marks
  -- dh1.adisk once): LegendKeys' key-item pattern (owned = dh1.key; a save that already rode keeps it)
  legendKey = { item = "annex_disk", row = 0x7E60, quest = "dh1", keep = { "dh1.rode" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M4_out", x = -60, z = -96 } },
    { id = "courier", text = "step_courier", flag = "beat_courier", where = { room = "M4_out", x = 34, z = -44 } },
    { id = "disk", text = "step_disk", flag = "key", where = { room = "M4_out", x = -60, z = -96 } },
    { id = "ride", text = "step_ride", flag = "rode", where = { room = "M4_out", x = -15, z = -197 } },
    { id = "guard", text = "step_guard", flag = "beat_guard", where = { room = "plus:annex_dock", x = 0, z = 0 } },
    { id = "slides", text = "step_slides", flag = "belt_power", where = { room = "plus:annex_slides", x = -130, z = 150 } },
    { id = "tube", text = "step_tube", flag = "lab", where = { room = "plus:annex_slides", x = 0, z = -170 } },
    { id = "director", text = "step_director", flag = "beat_director", where = { room = "plus:annex_lab", x = 0, z = -110 } },
    { id = "done", text = "step_done", flag = "done", where = { room = "plus:annex_lab", x = 0, z = -110 } },
  },
  typePuzzles = {
    { id = "slider_power", wired = true, obstacle = "slider_gen", type = "ELECTRIC", room = "plus:annex_slides",
      at = "the slider hall's generator at the foot of the west slider",
      what = "an ELECTRIC-type POKeMON charges the generator: the west slider turns and runs north",
      alt = "no ELECTRIC type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
  },
  -- the disc room side (polish6, user 2026-12-18: "use the game's own DISC SAUCER"): no second platform - the Under's own
  -- UFO saucer (M4_out character row 16, its own actor: DiscSets `own`) carries Wes off its centre station (Ride9's rider
  -- rule on joint 1, as native 70 does); it lifts on its hover clip and flies up and away, and comes back the same way
  discSets = {
    { id = "dh1_ufo_under", inRoom = "M4_out", room = "M4_out", row = 16, own = true, x = -15, y = 25, z = -197, mode = "ride",
      ride = { var = "dh1.ufo", joint = 1,
        depart = { value = 1, clip = 1, fly = { 0, 260, -300, 3.2 }, sound = 0x49d },
        arrive = { value = 2, clip = 1, from = { 0, 260, -300, 3.2 }, sound = 0x49d },
        step = { -15, -184 } } },
  },
  scripts = {
    talk_tallo = function(p)
      p.speaker("tallo")
      if p.flag("done") then p.say("tallo_after"); return end
      if not p.flag("asked") then
        p.say("tallo_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if not p.flag("key") then
        if p.flag("beat_courier") then
          p.say("tallo_disk")
          p.setFlag("key")
          p.speaker(nil)
          p.say("got_disk")
          p.speaker("tallo")
          p.say("tallo_fit")
        else
          p.say("tallo_wait")
          return
        end
      end
      p.say("tallo_board")
    end,
    -- polish6: the A-DISK used at the Under's disk reader (plus/dischunt/DiskUfo puts it in, then starts this)
    insert_disk = function(p)
      p.say("disk_in")
      if (p.var("home") or 1) ~= 1 then p.say("ufo_away") end
    end,
    -- the saucer's centre station (a trigger on its deck): with the A-DISK in the reader, Under -> the ANNEX LANDING.
    -- Without it the station is the disc's own (its script, the story disks): nothing is said here
    board_under = function(p)
      if not p.flag("key") or (p.var("disk") or 0) ~= 1 then return end
      if (p.var("home") or 1) ~= 1 then return end
      if not p.yesno("ufo_ask") then return end
      p.lock()
      p.setVar("ufo", 1)
      for _ = 1, 400 do p.wait(0.1); if (p.var("ufo") or 0) == 0 then break end end
      p.fade("out", 0.4)
      p.setVar("ufo", 1)
      p.warp("plus:annex_dock", 1)
      p.fade("in", 0.4)
      p.lock()
      for _ = 1, 400 do p.wait(0.1); if (p.var("ufo") or 0) == 0 then break end end
      p.unlock()
      if not p.flag("rode") then p.setFlag("rode"); p.say("ufo_landed") end
    end,
    -- the ANNEX LANDING's pad: back to the Under
    board_dock = function(p)
      if not p.yesno("ufo_back") then return end
      p.lock()
      p.setVar("ufo", 2)
      for _ = 1, 400 do p.wait(0.1); if (p.var("ufo") or 0) == 0 then break end end
      p.fade("out", 0.4)
      p.setVar("ufo", 2)
      p.warp("M4_out", 1)
      p.fade("in", 0.4)
      p.lock()
      for _ = 1, 400 do p.wait(0.1); if (p.var("ufo") or 0) == 0 then break end end
      p.unlock()
    end,
    -- the TUBE LIFT (Realgam Tower's capsule in its glass tube): the slider hall <-> the lab
    tube_up = function(p)
      if not p.yesno("tube_up_ask") then return end
      p.lock()
      p.setVar("tube", 1)
      for _ = 1, 400 do p.wait(0.1); if (p.var("tube") or 0) == 0 then break end end
      p.fade("out", 0.3)
      p.setVar("tube", 1)
      p.warp("plus:annex_lab", 1)
      p.fade("in", 0.3)
      p.lock()
      for _ = 1, 400 do p.wait(0.1); if (p.var("tube") or 0) == 0 then break end end
      p.unlock()
      if not p.flag("lab") then p.setFlag("lab"); p.say("lab_arrive") end
    end,
    tube_down = function(p)
      if not p.yesno("tube_down_ask") then return end
      p.lock()
      p.setVar("tube", 2)
      for _ = 1, 400 do p.wait(0.1); if (p.var("tube") or 0) == 0 then break end end
      p.fade("out", 0.3)
      p.setVar("tube", 2)
      p.warp("plus:annex_slides", 2)
      p.fade("in", 0.3)
      p.lock()
      for _ = 1, 400 do p.wait(0.1); if (p.var("tube") or 0) == 0 then break end end
      p.unlock()
    end,
    -- DIRECTOR ORMAND (talk -> battle -> the rig shut down)
    talk_ormand = function(p)
      p.speaker("ormand")
      if p.flag("beat_director") then
        if not p.flag("done") then reward(p) else p.say("ormand_gone") end
        return
      end
      p.say("ormand_intro")
      local r = p.trainer("director")
      if r == "won" then
        reward(p)
      end
    end,
    sign_dock = function(p) p.say("sign_dock") end,
    sign_slides = function(p) p.say("sign_slides") end,
    sign_lab = function(p) p.say("sign_lab") end,
  },
}
