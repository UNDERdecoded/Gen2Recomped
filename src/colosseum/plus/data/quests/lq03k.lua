-- COLOSSEUM+ LEGENDS round 5 (user 2026-12-17: the legendary areas locked behind KEYS from NEW MAIN QUESTS): the KEY QUEST
-- of LQ03 The Kiln Car - "The Yard Key" -> the YARD KEY (key item, + row 0x7E33, plus/legends/LegendKeys).
-- Opens at LQ03's own gate (the subway ride / the Under's lab chain, disc flag 1101 read only, + three circuit badges).
-- Giver: DORRIT, the depot's old switchwoman (new character; a disc character row by reference) at the IRONHOLLOW DEPOT
-- SPUR on R4, outside the gate KILNER's smugglers chained. Steps: DORRIT -> the yard's old KEY BOX by the road, buried under
-- a Snagem crate: a FIGHTING-type POKeMON smashes it (TYPE PUZZLE `heavy_crate`; the ORRE RANGERS lend one when nobody
-- can) - the hook is empty, a SNAGEM tag hangs on it -> the SNAGEM LOOKOUT watching the road (a battle) -> back to DORRIT:
-- the YARD KEY. Road content in ROAD units (x across, z along R4), joined at load (`roadAdds`). MIGRATION: a save already
-- in the depot (LQ03's keep flags) has the key without this quest.
local FIRST = { any = { { flag = "lq18.done" }, { flag = "lq03.asked" }, { flag = "lq03k.asked" }, { credits = true } } } -- cpcred1 (Mew / Mewtwo first: see lq01.lua)
local GATE = { all = { { discFlag = 1101 }, { badges = 3 }, FIRST } } -- cpcred1: + FIRST
local KEPT = { all = { { flag = "lq03.asked", is = false }, { flag = "lq03.car", is = false }, { flag = "lq03.done", is = false } } }
return {
  kind = "quest",
  id = "lq03k",
  title = "The Yard Key",
  type = "main",
  legendKeyOf = "lq03",
  offer = { all = { GATE, KEPT } },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r4", x = 370, z = 1960, label = "lq03k.where" },
  giver = "dorrit",
  flags = { "asked", "box", "key", "migrated" },
  speakers = { dorrit = { name = "dorrit_name", npc = "lq03k_dorrit" }, lookout = { name = "lookout_name", npc = "lq03k_lookout" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:road_r4", x = 370, z = 1960 } },
    { id = "box", text = "step_box", flag = "box", where = { room = "plus:road_r4", x = 350, z = 2060 } },
    { id = "lookout", text = "step_lookout", flag = "beat_lookout", where = { room = "plus:road_r4", x = 330, z = 2240 } },
    { id = "key", text = "step_key", flag = "key", where = { room = "plus:road_r4", x = 370, z = 1960 } },
  },
  typePuzzles = {
    { id = "key_box", wired = true, obstacle = "lq03k_crate", type = "FIGHTING", room = "plus:road_r4", at = "the yard's old key box by the road",
      what = "a FIGHTING-type POKeMON smashes the Snagem crate dumped over the key box",
      alt = "no FIGHTING type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
  },
  roadAdds = {
    room = "plus:road_r4",
    npcs = {
      { id = "lq03k_dorrit", char = 53, x = 370, y = 18, z = 1960, f = 270, talk = "lq03k.talk_dorrit", name = "lq03k.dorrit_name",
        when = GATE }, -- (stays by the gate: the after line)
      { id = "lq03k_lookout", char = 41, x = 330, y = 18, z = 2240, f = 180, trainer = "lq03k.lookout", sight = 50, name = "lq03k.lookout_name",
        when = { all = { GATE, { flag = "lq03k.box" }, { flag = "lq03k.key", is = false } } } },
    },
    obstacles = {
      { id = "lq03k_crate", kind = "type", thing = "heavy_crate", x = 350, y = 0, z = 2060, f = 270, flag = "lq03k.box",
        look = "lq03k.crate_look", hint = "lq03k.crate_hint", doneLook = "lq03k.crate_done", when = GATE },
    },
    -- the crate wears the disc's weathered crate (by reference) until it is smashed (legends/LegendField legendSkins)
    legendSkins = { { id = "lq03k_crate", piece = "outskirt.crate_weathered_a", scale = 0.45, unsolved = true } },
  },
  scripts = {
    talk_dorrit = function(p)
      p.speaker("dorrit")
      if p.flag("key") then p.say("dorrit_after"); return end
      if not p.flag("asked") then
        p.say("dorrit_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if p.flag("beat_lookout") then
        p.say("dorrit_key")
        p.setFlag("key")
        p.speaker(nil)
        p.say("got_key")
        p.speaker("dorrit")
        p.say("dorrit_go")
        p.setQuest("done")
        return
      end
      if p.flag("box") then p.say("dorrit_lookout"); return end
      p.say("dorrit_wait")
    end,
  },
}
