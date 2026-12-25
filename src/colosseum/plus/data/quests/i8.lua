-- COLOSSEUM+ LEGENDS round 13: chapter I8 "Eve of the Tower" - its MAIN quest (COLOSSEUM_PLUS.md 3.4 I8, 4 SQ42-SQ43,
-- 10.6). Gate: Realgam Tower opens (disc flag 1117: the Under lab's NETT, the map's D4 place), READ ONLY. It belongs to the
-- night before the first dome battle and, like I1-I7, stays open afterwards (nothing in it touches the tower's story).
-- The story: SABLE (I6's signals officer, an informant since) still listens to Cipher's frequencies. VESK - the officer who
-- slipped off the freight train in I7 - went down the old tunnel and on along the forgotten ORE LINE under the hill to its
-- RAILHEAD below the Rustgate workings, where he is loading the last freight of Shadow POKeMON for Realgam's domes. Wes:
--   SABLE by the Rustgate mine head in Pyrite -> the RUSTGATE ADIT's west drift: a BULKHEAD, its old welds cut (a door this
--   chapter adds to plus:i3_adit) -> THE OLD ORE LINE (plus:i8_oreline: LOADER GRUSK - Shadow MANECTRIC; a collapsed stretch
--   over a pit: a GHOST type draws the old walkway out of the dark; CIPHER PEON NIBB; a miner's tin) -> THE RAILHEAD VAULT
--   (plus:i8_vault: three ore cars loaded with cages; VESK - Shadow MACHAMP, a 3.7 re-issue holder; DEPUTY RHEA of the
--   Pyrite police (I3's SQ20) arrives and takes him; the RELEASE LEVER opens the cages) -> back to SABLE: RARE CANDY x2, the
--   LIGHT TRAIL HINT (journal), the eve scene (the chapter's ending beat).
-- Side quests: SQ42 Farewells (the four towns: OSSIE in Phenac, DEPUTY RHEA in Pyrite, OLD TOBIN in Agate, MERRIT in the
-- Under), SQ43 Corra's Last Run (CORRA's last parcel, Phenac -> the Agate Day-Care's runner PIP).
local OFFER = { discFlag = 1117 }
local ASKED = { flag = "i8.asked" }
-- a short field scene in the game's style (legends12's helper: scene lock, letterbox bars, the scene camera along `shots`,
-- the "!" over a person, lines; once per `flag`; none can be replayed, so no skip)
local function scene(p, flag, shots)
  if not (p.sceneCam and p.lock) then return false end
  if p.flag(flag) then return false end
  p.setFlag(flag)
  p.lock(); p.wait(0.2); p.sceneBars(true)
  for i, s in ipairs(shots) do
    p.sceneCam({ eye = s.eye, at = s.at, secs = (i == 1) and 0 or (s.secs or 1.6) })
    p.wait(((i == 1) and 0 or (s.secs or 1.6)) + (s.hold or 0.5))
    if s.alert then p.alert(s.alert); p.wait(0.7) end
    if s.say then p.speaker(s.who); p.say(s.say) end
  end
  p.sceneEnd(0.8); p.wait(0.9); p.sceneBars(false); p.unlock()
  return true
end

return {
  kind = "quest",
  id = "i8",
  title = "Eve of the Tower",
  type = "main",
  chapter = "I8",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M2_out", x = 52, z = 206, label = "i8.where" },
  giver = "sable",
  flags = { "asked", "scene_line", "seen_line", "beat_grusk", "beat_nibb", "path", "cache", "scene_vault", "beat_vesk", "scene_caught",
    "freed", "rewarded", "scene_eve", "done" },
  speakers = {
    sable = { name = "sable_name", npc = "i8_sable" },
    vesk = { name = "vesk_name", npc = "i8_vesk" },
    rhea = { name = "rhea_name", npc = "i8_rhea" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M2_out", x = 52, z = 206 } },
    { id = "line", text = "step_line", flag = "seen_line", where = { room = "plus:i3_adit", x = -140, z = 30 } },
    { id = "path", text = "step_path", flag = "path", where = { room = "plus:i8_oreline", x = 0, z = -120 } },
    { id = "vesk", text = "step_vesk", flag = "beat_vesk", where = { room = "plus:i8_vault", x = 0, z = -90 } },
    { id = "cages", text = "step_cages", flag = "freed", where = { room = "plus:i8_vault", x = -110, z = -110 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M2_out", x = 52, z = 206 } },
  },
  typePuzzles = {
    { id = "path", wired = true, obstacle = "i8_ghost_path", type = "GHOST", room = "plus:i8_oreline", at = "the collapsed stretch of the old ore line (a pit under the rails)",
      what = "a GHOST-type POKeMON draws the old walkway out of the dark: the way on to the railhead",
      alt = "no GHOST type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
  },
  -- THE BULKHEAD in the Rustgate adit's west drift (legends/LegendKeys roomAdds: a door on another + room, no edit to its
  -- file; legends/LegendShapeRooms keeps the drift to it open in the adit's shape)
  roomAdds = {
    { room = "plus:i3_adit",
      doors = { { id = "to_i8_line", x = -146, y = 0, z = 30, r = 10, to = { room = "plus:i8_oreline", entry = 1 }, when = ASKED } },
      triggers = { { id = "i8_bulkhead_shut", x = -134, z = 30, w = 8, d = 20, script = "i8.bulkhead", when = { all = { OFFER, { flag = "i8.asked", is = false } } } } },
      props = {
        { id = "i8_bulkhead", piece = "bk_under.door_frame", x = -148, y = 0, z = 30, f = 90, solid = false },
        { id = "i8_bulk_lamp", piece = "lights.barrel_lantern", x = -126, y = 0, z = 6, f = 90, solid = false, when = OFFER },
        { id = "i8_bulk_sparks", piece = "pyrite.barrel_sheet", x = -128, y = 0, z = 56, f = 90, solid = false },
      },
      entries = { { key = "i8:to_i8_line", at = { -124, 0, 30, 90 }, backDoor = { room = "plus:i8_oreline", door = "to_adit" } } },
    },
  },
  scripts = {
    talk_sable = function(p)
      p.speaker("sable")
      if p.flag("done") then p.say("sable_after"); return end
      if p.flag("freed") then
        p.say("sable_back")
        if not p.flag("rewarded") then
          p.giveItem(68, 2) -- RARE CANDY x2 (the plan's I8 reward)
          p.setFlag("rewarded")
        end
        p.say("sable_hint")
        p.say("sable_line")
        -- legends13 SCENE (the chapter's ending beat): the eve - the camera lifts off the mine head to the canyon sky, where
        -- the tower's glow stands far off
        -- (shots by subject, scenes interim rule 2026-12-19: SABLE; the mine head's headframe against the canyon sky; SABLE)
        -- townfit1: the shots follow SABLE to his new spot (40,208 -> 52,206, overlays/M2_out_i8.lua)
        local played = scene(p, "scene_eve", { { eye = { 52, 62, 254 }, at = { 52, 14, 206 }, hold = 0.4 },
          { eye = { 40, 130, 330 }, at = { 10, 20, 200 }, secs = 2.6, say = "eve_1" },
          { eye = { 52, 92, 290 }, at = { 52, 14, 206 }, secs = 2.0, say = "eve_2", alert = "i8_sable" } })
        if not played then p.speaker(nil); p.say("eve_1") end
        p.setFlag("done"); p.setQuest("done")
        return
      end
      if not p.flag("asked") then
        p.say("sable_ask")
        if not p.yesno("sable_will") then p.say("sable_later"); return end
        p.setFlag("asked"); p.setQuest("active")
        p.say("sable_go")
        return
      end
      p.say("sable_wait")
    end,
    bulkhead = function(p) p.speaker(nil); p.say("bulkhead_shut") end,
    -- THE OLD ORE LINE
    line = function(p)
      if p.flag("asked") and not p.flag("seen_line") then
        p.setFlag("seen_line")
        -- legends13 SCENE: the first look down the old line - the rails running on into the dark, the collapsed stretch ahead
        -- (shots by subject: the track running north past the loader's spur; the collapsed stretch over the pit)
        local played = scene(p, "scene_line", { { eye = { 0, 34, 210 }, at = { 20, 8, 90 }, hold = 0.3 },
          { eye = { 10, 40, -40 }, at = { 0, 0, -120 }, secs = 2.4, hold = 0.6, say = "line_first" } })
        if not played then p.speaker(nil); p.say("line_first") end
      end
    end,
    cache = function(p)
      p.speaker(nil)
      if p.flag("cache") then p.say("cache_empty"); return end
      p.giveItem(35, 1) -- MAX ETHER (the disc's row: ETHER 34)
      p.setFlag("cache"); p.say("cache_find")
    end,
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    line_sign = function(p) p.speaker(nil); p.say("line_sign") end,
    -- THE RAILHEAD VAULT
    vault = function(p)
      if not p.flag("asked") or p.flag("beat_vesk") then return end
      -- legends13 SCENE: the railhead - the camera along the loaded ore cars to VESK on the deck ("!")
      local played = scene(p, "scene_vault", { { eye = { -120, 50, 60 }, at = { -80, 10, -150 }, hold = 0.4 },
        { eye = { 120, 50, 40 }, at = { 80, 10, -150 }, secs = 2.6, say = "vault_first" },
        { eye = { -70, 34, -136 }, at = { 0, 14, -100 }, secs = 1.8, alert = "i8_vesk" } })
      if not played then p.speaker(nil); p.say("vault_first") end
    end,
    talk_vesk = function(p)
      p.speaker("vesk")
      if p.flag("beat_vesk") then p.say("vesk_gone"); return end
      p.say("vesk_intro")
      local r = p.trainer("vesk")
      if r ~= "won" then return end
      p.speaker("vesk"); p.say("vesk_after2")
      p.setFlag("beat_vesk")
      -- legends13 SCENE: VESK caught - DEPUTY RHEA comes in from the line with the Pyrite police
      local played = scene(p, "scene_caught", { { eye = { -70, 34, -136 }, at = { 0, 14, -100 }, hold = 0.3 },
        { eye = { 90, 30, -120 }, at = { 30, 14, -70 }, secs = 1.6, alert = "i8_rhea", say = "vesk_caught", who = "rhea" } })
      if not played then p.speaker("rhea"); p.say("vesk_caught") end
    end,
    talk_rhea = function(p) p.speaker("rhea"); p.say("rhea_line") end,
    lever = function(p)
      p.speaker(nil)
      if p.flag("freed") then p.say("lever_done"); return end
      if not p.flag("beat_vesk") then p.say("lever_guarded"); return end
      p.say("lever_look")
      if not p.yesno("lever_ask") then return end
      p.setFlag("freed")
      p.say("lever_thrown")
    end,
    vault_sign = function(p) p.speaker(nil); p.say("vault_sign") end,
  },
}
