-- COLOSSEUM+ LEGENDS round 7: chapter I3 "Rustgate" - its MAIN quest (COLOSSEUM_PLUS.md 3.4 I3, 9 #5).
-- Gate: Pyrite's Colosseum won (disc flag 1033), READ ONLY; the chapter belongs before Mt. Battle (1071) but, like I2, it
-- stays open afterwards if it was never started (nothing in it names a later story place).
-- Giver: WHIT, one of DUKING's people (new character; a disc character row by reference) at the RUSTGATE MINE HEAD in
-- Pyrite's south canyon (overlays/M2_out_i3.lua). Villains: GRAVEL, a Snagem mine boss working the old mine for Cipher
-- (the roster's holder of the I3 Shadows), and BRASK, the Cipher cell boss (recurring: E2's recovery cells), who escapes.
-- The story: POKeMON vanish from Pyrite before they reach the Under. DUKING's people tracked lamp light into the long-shut
-- RUSTGATE MINE. Wes goes down (5 rooms built: plus:i3_adit, i3_haulage, i3_gallery, i3_cells, i3_lab): a CAVE-IN in the
-- adit (TYPE PUZZLE: ROCK), the haulage shaft's POINTS lever and its torn SPAN (STEEL) - then the MINE-CART RIDE down the
-- shaft (GymMech14 rider + legends/LegendRide's ride camera) - the ore gallery's TAILINGS slide (GROUND), its COLLAPSING
-- floor and the ORE CRATES (FIGHTING), GRAVEL at the HOLDING CELLS (Shadow NUMEL + Shadow BALTOY), the pens opened (a
-- stray NUMEL rescued), and BRASK's DEEP LAB (Shadow ONIX in a double). BRASK escapes up the lab's shaft. Reward: a
-- HARD STONE (and the POKeMON). Side quests (section 4): SQ19 Ore Samples, SQ20 Missing Officer, SQ21 Duking's Ledger,
-- SQ23 Quill's Lamp (quests/sq19..sq23); SQ17 (a trade), SQ18 (the cart time trial) and SQ22 (the alley rumble) wait.
local OFFER = { discFlag = 1033 }
return {
  kind = "quest",
  id = "i3",
  title = "Rustgate",
  type = "main",
  chapter = "I3",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M2_out", x = -14, z = 196, label = "i3.where" },
  giver = "whit",
  flags = { "asked", "rubble", "points", "span", "down", "tailings", "crates", "gallery", "beat_gravel", "numel", "beat_brask", "done",
    "seen_adit", "seen_haulage", "seen_cells", "seen_lab" },
  speakers = {
    whit = { name = "whit_name", npc = "i3_whit" },
    gravel = { name = "gravel_name", npc = "i3_gravel" },
    brask = { name = "brask_name", npc = "i3_brask" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M2_out", x = -14, z = 196 } },
    { id = "rubble", text = "step_rubble", flag = "rubble", where = { room = "plus:i3_adit", x = 0, z = -150 } },
    { id = "points", text = "step_points", flag = "points", where = { room = "plus:i3_haulage", x = 40, z = -226 } },
    { id = "down", text = "step_down", flag = "down", where = { room = "plus:i3_haulage", x = -120, z = -230 } },
    { id = "gallery", text = "step_gallery", flag = "gallery", where = { room = "plus:i3_gallery", x = 0, z = -170 } },
    { id = "gravel", text = "step_gravel", flag = "beat_gravel", where = { room = "plus:i3_cells", x = 0, z = -120 } },
    { id = "numel", text = "step_numel", flag = "numel", where = { room = "plus:i3_cells", x = -120, z = -40 } },
    { id = "brask", text = "step_brask", flag = "beat_brask", where = { room = "plus:i3_lab", x = 0, z = -110 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M2_out", x = -14, z = 196 } },
  },
  typePuzzles = {
    { id = "rubble", wired = true, obstacle = "rubble", type = "ROCK", room = "plus:i3_adit", at = "the cave-in across the adit's drift",
      what = "a ROCK-type POKeMON shoulders the fallen rock aside: the drift to the haulage shaft is open",
      alt = "no ROCK type: the ORRE RANGERS' loan GEODUDE (the kit's no-soft-lock rule)" },
    { id = "span", wired = true, obstacle = "span", type = "STEEL", room = "plus:i3_haulage", at = "the torn rail span at the top station",
      what = "a STEEL-type POKeMON bends a plate across the gap: the cart's rails meet again",
      alt = "no STEEL type: the loan MAGNEMITE" },
    { id = "tailings", wired = true, obstacle = "tailings", type = "GROUND", room = "plus:i3_gallery", at = "the tailings slide in the gallery",
      what = "a GROUND-type POKeMON digs a way through the slid tailings", alt = "no GROUND type: the loan SANDSHREW" },
    { id = "crates", wired = true, obstacle = "crates", type = "FIGHTING", room = "plus:i3_gallery", at = "the toppled ore crates",
      what = "a FIGHTING-type POKeMON heaves the ore crates out of the passage", alt = "no FIGHTING type: the loan MACHOP" },
  },
  scripts = {
    -- WHIT at the mine head: the ask, the wait, the thanks
    talk_whit = function(p)
      p.speaker("whit")
      if p.flag("done") then p.say("whit_after"); return end
      if p.flag("beat_brask") then
        p.say("whit_thanks")
        p.giveItem(204, 1) -- HARD STONE (the disc's row)
        p.setFlag("done"); p.setQuest("done")
        return
      end
      if not p.flag("asked") then
        p.say("whit_ask")
        p.setFlag("asked"); p.setQuest("active")
        p.say("whit_door")
        return
      end
      p.say("whit_wait")
    end,
    -- the lamp house door before WHIT has asked
    gate_closed = function(p) if not p.flag("asked") then p.speaker(nil); p.say("gate_locked") end end,
    -- first steps into the rooms
    adit = function(p) if not p.flag("seen_adit") then p.setFlag("seen_adit"); p.speaker(nil); p.say("adit_first") end end,
    haulage = function(p) if not p.flag("seen_haulage") then p.setFlag("seen_haulage"); p.speaker(nil); p.say("haulage_first") end end,
    cells = function(p) if not p.flag("seen_cells") then p.setFlag("seen_cells"); p.speaker(nil); p.say("cells_first") end end,
    lab = function(p) if not p.flag("seen_lab") then p.setFlag("seen_lab"); p.speaker(nil); p.say("lab_first") end end,
    -- the miners' FIRST-AID BOXES (the lamp room, the bottom station, the crew's crate at the cells): a rest before the next stretch
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    -- the bottom station: the ride is over
    down = function(p) if not p.flag("down") then p.setFlag("down"); p.speaker(nil); p.say("down_line") end end,
    -- the gallery's head: across the gallery
    gallery = function(p) if not p.flag("gallery") then p.setFlag("gallery"); p.speaker(nil); p.say("gallery_line") end end,
    -- GRAVEL at the holding cells
    talk_gravel = function(p)
      p.speaker("gravel")
      if p.flag("beat_gravel") then p.say("gravel_beaten"); return end
      p.say("gravel_intro")
      local r = p.trainer("gravel")
      if r ~= "won" then return end
      p.speaker("gravel")
      p.say("gravel_runs")
      p.speaker(nil)
      p.say("gravel_keys")
    end,
    -- the pens' release: the stolen POKeMON go home; a stray NUMEL stays with Wes
    pens = function(p)
      if p.flag("numel") then return end
      p.speaker(nil)
      if not p.flag("beat_gravel") then p.say("pens_locked"); return end
      p.say("pens_open")
      local got = p.givePokemon(339, 28) -- NUMEL (the disc's species row); six along: the PC (PlusField, legends r6)
      if got then
        p.setFlag("numel")
        p.say(got == "pc" and "numel_pc" or "numel_joined")
      else
        p.say("numel_full")
      end
    end,
    -- BRASK in the deep lab: the double, then he escapes
    talk_brask = function(p)
      p.speaker("brask")
      if p.flag("beat_brask") then return end
      p.say("brask_intro")
      local r = p.trainer("brask")
      if r ~= "won" then return end
      p.setFlag("beat_brask")
      p.speaker("brask")
      p.say("brask_escape")
      p.speaker(nil)
      p.say("brask_gone")
    end,
  },
}
