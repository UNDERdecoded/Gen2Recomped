-- COLOSSEUM+ LIGHT round 4: the RELIC STONE's sanctuary (disc room M3_shrine_1F, by reference) - chapter E9 "Relic Depths"
-- (COLOSSEUM_PLUS.md 3.5 E9). Once the three sealed hearts are opened (+ flag e9.gate, plus/light/LightDepths), the walk up
-- to the stone wakes it: it sings, SEFA (LIGHT r2's i4_sefa, east of the stone - nothing of the I4 / E17 people moves)
-- reads it - the RELIC CIRCLE's sun-dais has opened (rooms/relic_circle.lua: the drum's well and its door).
return {
  kind = "overlay",
  room = "M3_shrine_1F",
  triggers = {
    { id = "e9_stone", x = 0, y = 0, z = 22, w = 26, d = 6, script = "e9.stone", when = { all = { { flag = "e9.gate" }, { flag = "e9.asked", is = false } } } },
  },
}
