-- COLOSSEUM+ CPLUS-GEMS-1 (-- cpgems1): PYRITE TOWN (disc room M2_out, by reference) - HOSK THE GEM CUTTER's stall by the
-- market gate, there after the credits. USER 2026-12-26 (verbatim): "Add all of this for the gem cutter explain it's only
-- taking a small piece and you can keep the stone so they're still usable". He chips only a sliver off a legendary GEM to
-- cut a charm Wes can wear in the field; the gem goes straight back into the bag, whole and still usable (quest gcut,
-- plus/legends/GemCrafts).
local POST = { credits = true }
return {
  kind = "overlay",
  room = "M2_out",
  npcs = {
    -- (first real-app look: at 44,138 the market gate's sign arch hid him from the field camera -> out on the open street)
    { id = "gcut_hosk", char = 16, x = 30, y = 0, z = 196, f = 0, talk = "gcut.talk_hosk", name = "gcut.hosk_name", when = POST },
  },
  props = {
    { id = "gcut_bench", piece = "original3.workbench", x = 30, y = 0, z = 184, f = 0, scale = 0.45, when = POST },
    { id = "gcut_lamp", piece = "lights.barrel_lantern", x = 44, y = 0, z = 186, f = 0, solid = false, when = POST },
  },
}
