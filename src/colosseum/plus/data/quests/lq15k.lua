-- COLOSSEUM+ LEGENDS round 15: the KEY QUEST of LQ15 "The Grove Hunt" - "The Ring of Hours" -> the HOURS KEY (key item, + row
-- 0x7E3F = 0x7E30 + 15, plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys). Opens at LQ15's gate: E9 RELIC DEPTHS done (the
-- three sealed hearts opened; E9 ends at the TIME GROVE's great door in the SHIFTING HALL, LIGHT r4).
-- Giver: KEEPER LIORA (new; the last keeper of the grove) at the great door. Steps: LIORA -> the THORN-ROOTS the grove grew
-- over the door's foot when FENN's men forced it (TYPE PUZZLE FIRE `brambles`; the RANGERS' loan otherwise) -> TRACKER RUSH,
-- FENN's man still watching the arches (sight; + Shadow TANGELA sh134) -> LIORA hands over the HOURS KEY -> the door turns.
-- All on the SHIFTING HALL by legends/LegendKeys roomAdds (no edit to LIGHT's room file): LIORA, RUSH, the thorns, the door.
local GATE = { flag = "e9.done" }
local HAVE = { any = { { flag = "lq15k.key" }, { flag = "lq15.asked" }, { flag = "lq15.done" } } }
return {
  kind = "quest",
  id = "lq15k",
  title = "The Ring of Hours",
  type = "main",
  chapter = "E9",
  legendKeyOf = "lq15",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e9_shift", x = 40, z = -190, label = "lq15k.where" },
  giver = "liora",
  flags = { "asked", "thorns", "key" },
  speakers = { liora = { name = "liora_name", npc = "lq15k_liora" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:e9_shift", x = 40, z = -190 } },
    { id = "thorns", text = "step_thorns", flag = "thorns", where = { room = "plus:e9_shift", x = 0, z = -230 } },
    { id = "rush", text = "step_rush", flag = "beat_rush", where = { room = "plus:e9_shift", x = -80, z = 110 } },
    { id = "key", text = "step_key", flag = "key", where = { room = "plus:e9_shift", x = 40, z = -190 }, npc = "lq15k_liora" },
  },
  typePuzzles = {
    { id = "thorns", wired = true, obstacle = "lq15k_thorns", type = "FIRE", room = "plus:e9_shift", at = "the thorn-roots over the TIME GROVE's great door",
      what = "a FIRE-type POKeMON burns the thorn-roots back into the stone: the door's ring is free",
      alt = "no FIRE type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
  },
  roomAdds = {
    { room = "plus:e9_shift",
      npcs = {
        { id = "lq15k_liora", char = 13, x = 40, y = 0, z = -190, f = 270, talk = "lq15k.talk_liora", name = "lq15k.liora_name",
          when = { all = { GATE, { flag = "lq15.done", is = false } } } },
        { id = "lq15k_rush", char = 41, x = -80, y = 0, z = 110, f = 90, trainer = "lq15k.rush", sight = 50, name = "lq15k.rush_name",
          when = { flag = "lq15k.asked" } },
      },
      obstacles = {
        { id = "lq15k_thorns", kind = "type", thing = "brambles", x = 0, y = 0, z = -231, f = 0, w = 84, d = 8, flag = "lq15k.thorns",
          look = "lq15k.thorns_look", hint = "lq15k.thorns_hint", solvedLine = "lq15k.thorns_solved", doneLook = "lq15k.thorns_done",
          when = GATE },
      },
      doors = { { id = "to_lq15_grove", x = 0, y = 0, z = -244, r = 10, to = { room = "plus:lq15_grove", entry = 1 }, when = HAVE } },
    },
  },
  scripts = {
    talk_liora = function(p)
      p.speaker("liora")
      if p.flag("key") then p.say("liora_after"); return end
      if not p.flag("asked") then
        p.say("liora_ask")
        p.setFlag("asked"); p.setQuest("active")
        return
      end
      if not p.flag("thorns") then p.say("liora_wait"); return end
      if not p.flag("beat_rush") then p.say("liora_rush"); return end
      p.say("liora_key")
      p.setFlag("key")
      p.speaker(nil); p.say("got_key")
      p.setQuest("done")
    end,
  },
}
