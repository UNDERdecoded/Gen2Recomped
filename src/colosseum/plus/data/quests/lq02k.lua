-- COLOSSEUM+ LEGENDS round 5 (user 2026-12-17: the legendary areas locked behind KEYS from NEW MAIN QUESTS): the KEY QUEST
-- of LQ02 The Storm Mast - "The Lineworkers' Key" -> the MAST KEY (key item, + row 0x7E32, plus/legends/LegendKeys).
-- Opens at LQ02's own gate (the Under's lab chain, disc flag 1101 read only, + three circuit badges). Giver: TEO, a young
-- lineworker (new character; a disc character row by reference) at the WATCHTOWER MESA trail mouth on R3 The Dust Road,
-- outside the fence gate the WEATHER UNIT re-locked. Steps: TEO -> the dead RELAY BOX by the road: an ELECTRIC-type POKeMON
-- wakes it (TYPE PUZZLE `generator`; the ORRE RANGERS lend one when nobody can) and its last log names who signed the key
-- ring out -> the WEATHER UNIT SIGNAL RUNNER camped up the road (a battle) -> back to TEO: the MAST KEY.
-- Road content in ROAD units (x across, z along R3), joined to ROAD's room at load (`roadAdds`, LegendKeys.roadAdd) - the
-- road files stay ROAD's. MIGRATION: a save already on the mesa (LQ02's keep flags) has the key without this quest.
local FIRST = { any = { { flag = "lq18.done" }, { flag = "lq02.asked" }, { flag = "lq02k.asked" }, { credits = true } } } -- cpcred1 (Mew / Mewtwo first: see lq01.lua)
local GATE = { all = { { discFlag = 1101 }, { badges = 3 }, FIRST } } -- cpcred1: + FIRST
local KEPT = { all = { { flag = "lq02.asked", is = false }, { flag = "lq02.climbed", is = false }, { flag = "lq02.done", is = false } } }
return {
  kind = "quest",
  id = "lq02k",
  title = "The Lineworkers' Key",
  type = "main",
  legendKeyOf = "lq02",
  -- legends r10: LQ02 depends on chapter I6 (the relay station on the mesa's foot) - the key quest is offered once I6 is done;
  -- a save that already asked it (or holds the key / is on the mesa: KEPT) keeps it
  offer = { all = { GATE, KEPT, { any = { { flag = "i6.done" }, { flag = "lq02k.asked" }, { flag = "lq02k.key" } } } } },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r3", x = 330, z = 11490, label = "lq02k.where" },
  giver = "teo",
  flags = { "asked", "relay", "key", "migrated" },
  speakers = { teo = { name = "teo_name", npc = "lq02k_teo" }, runner = { name = "runner_name", npc = "lq02k_runner" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:road_r3", x = 330, z = 11490 } },
    { id = "relay", text = "step_relay", flag = "relay", where = { room = "plus:road_r3", x = 300, z = 11560 } },
    { id = "runner", text = "step_runner", flag = "beat_runner", where = { room = "plus:road_r3", x = 300, z = 11760 } },
    { id = "key", text = "step_key", flag = "key", where = { room = "plus:road_r3", x = 330, z = 11490 } },
  },
  typePuzzles = {
    { id = "relay_box", wired = true, obstacle = "lq02k_relay", type = "ELECTRIC", room = "plus:road_r3", at = "the dead relay box by the trail mouth",
      what = "an ELECTRIC-type POKeMON wakes the relay box; its last log names who signed out the key ring",
      alt = "no ELECTRIC type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
  },
  roadAdds = {
    room = "plus:road_r3",
    npcs = {
      { id = "lq02k_teo", char = 20, x = 330, y = 18, z = 11490, f = 270, talk = "lq02k.talk_teo", name = "lq02k.teo_name",
        when = GATE }, -- (stays by the gate: the after line)
      { id = "lq02k_runner", char = 30, x = 300, y = 18, z = 11760, f = 180, trainer = "lq02k.runner", sight = 50, name = "lq02k.runner_name",
        when = { all = { GATE, { flag = "lq02k.relay" }, { flag = "lq02k.key", is = false } } } },
    },
    obstacles = {
      { id = "lq02k_relay", kind = "type", thing = "generator", x = 300, y = 0, z = 11560, f = 270, flag = "lq02k.relay",
        look = "lq02k.relay_look", hint = "lq02k.relay_hint", doneLook = "lq02k.relay_done", when = GATE },
    },
    -- the relay box wears the disc's Cipher-lab generator unit (by reference; legends/LegendField legendSkins), lit by the road
    legendSkins = { { id = "lq02k_relay", piece = "cipher_lab.generator", scale = 0.9 } },
  },
  scripts = {
    talk_teo = function(p)
      p.speaker("teo")
      if p.flag("key") then p.say("teo_after"); return end
      if not p.flag("asked") then
        if not p.flag("i6.done") then p.say("teo_i6"); return end -- legends r10: chapter I6 first (the relay station)
        p.say("teo_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if p.flag("beat_runner") then
        p.say("teo_key")
        p.setFlag("key")
        p.speaker(nil)
        p.say("got_key")
        p.speaker("teo")
        p.say("teo_go")
        p.setQuest("done")
        return
      end
      if p.flag("relay") then p.say("teo_runner"); return end
      p.say("teo_wait")
    end,
  },
}
