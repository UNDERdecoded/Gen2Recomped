-- COLOSSEUM+ UMBRAL round 3: the RELIC STONE's sanctuary (disc room M3_shrine_1F, by reference) - SQ63 "After the Gold"
-- (chapter E17, COLOSSEUM_PLUS.md 21.8). TAMSIN waits on the dais's south-west corner, off the walk to the stone (LIGHT
-- r2's I4 people stand east / west / north of the stone - overlays/M3_shrine_1F_i4.lua; nothing of theirs moves).
return {
  kind = "overlay",
  room = "M3_shrine_1F",
  npcs = {
    { id = "sq63_tamsin_stone", char = 31, x = -16, y = 0, z = 34, f = 90, talk = "sq63.talk_stone", name = "sq63.tamsin_name", when = { flag = "sq63.asked" } },
  },
}
