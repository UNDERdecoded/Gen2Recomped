-- COLOSSEUM+ LEGENDS round 5 (user 2026-12-17: "The LEGENDARY AREAS should be LOCKED behind KEYS received via NEW MAIN
-- QUESTS"): the KEY QUEST of LQ01 Frostvein Hollow - "A Pass in the Ice" -> the WEATHER PASS (key item, + row 0x7E31,
-- plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 "keys").
-- Opens at LQ01's own gate (DAKIM beaten, disc flag 2678 read only, + two circuit badges). Giver: RANGER CALLA (new
-- character; a disc character row by reference) at the old west trail's mouth on Mt. Battle's west lawn, where the
-- WEATHER UNIT chained the gate shut. Steps: CALLA -> the WEATHER UNIT COURIER who carries the unit's pass cards (a battle
-- on the lawn) -> his cold case froze the card solid: a FIRE-type POKeMON thaws it (the TYPE PUZZLE kit, `ice_wall`; the
-- ORRE RANGERS lend one when nobody can - no soft-lock) -> back to CALLA, who reads the card: the WEATHER PASS. The trail
-- gate then opens and LQ01 goes on as before.
-- MIGRATION (LegendKeys): a save already up the trail (any of LQ01's keep flags) has the pass without this quest.
local FIRST = { any = { { flag = "lq18.done" }, { flag = "lq01.asked" }, { flag = "lq01k.asked" }, { credits = true } } } -- cpcred1 (Mew / Mewtwo first: see lq01.lua)
local GATE = { all = { { discFlag = 2678 }, { badges = 2 }, FIRST } } -- cpcred1: + FIRST
local KEPT = { all = { { flag = "lq01.clue1", is = false }, { flag = "lq01.clue2", is = false }, { flag = "lq01.clue3", is = false },
  { flag = "lq01.hollow", is = false }, { flag = "lq01.done", is = false } } }
return {
  kind = "quest",
  id = "lq01k",
  title = "A Pass in the Ice",
  type = "main",
  legendKeyOf = "lq01",
  offer = { all = { GATE, KEPT } },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "D2_out", x = -70, z = 64, label = "lq01k.where" },
  giver = "calla",
  flags = { "asked", "case", "key", "migrated" },
  speakers = { calla = { name = "calla_name", npc = "lq01k_calla" }, courier = { name = "courier_name", npc = "lq01k_courier" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "D2_out", x = -70, z = 64 } },
    { id = "courier", text = "step_courier", flag = "beat_courier", where = { room = "D2_out", x = -20, z = 30 } },
    { id = "thaw", text = "step_thaw", flag = "case", where = { room = "D2_out", x = -34, z = 30 } },
    { id = "key", text = "step_key", flag = "key", where = { room = "D2_out", x = -70, z = 64 } },
  },
  typePuzzles = {
    { id = "cold_case", wired = true, obstacle = "lq01k_case", type = "FIRE", room = "D2_out", at = "the courier's cold case",
      what = "a FIRE-type POKeMON thaws the courier's cold case: the pass card inside comes free",
      alt = "no FIRE type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
  },
  scripts = {
    talk_calla = function(p)
      p.speaker("calla")
      if p.flag("key") then p.say("calla_after"); return end
      if not p.flag("asked") then
        p.say("calla_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if p.flag("case") then
        p.say("calla_card")
        p.setFlag("key")
        p.speaker(nil)
        p.say("got_key")
        p.speaker("calla")
        p.say("calla_go")
        p.setQuest("done")
        return
      end
      if p.flag("beat_courier") then p.say("calla_case"); return end
      p.say("calla_wait")
    end,
    -- the chained trail gate: why it is shut (LQ01's gate first, then the pass)
    gate_line = function(p)
      if p.flag("key") or p.flag("lq01.hollow") or p.flag("lq01.done") or p.flag("lq01.clue1") then return end
      p.speaker(nil)
      p.say("gate_chained")
      if not (p.discFlag(2678) and p.badges() >= 2) then p.say("gate_not_yet"); return end
      if not p.flag("asked") then p.say("gate_ask_calla") else p.say("gate_need_pass") end
    end,
  },
}
