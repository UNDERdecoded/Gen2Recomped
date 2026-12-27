-- COLOSSEUM+ CPLUS-GEMS-2 (-- cpgems2): the legendaries' SPIRIT battles (plus/legends/GemCrafts2). Never wild in the field:
-- only a script calls them (p.wild). spirit_<lq> = the RESONANCE ALTAR's spirit rematch at a lit pedestal (full power, Lv 70,
-- not a Shadow, never caught, no running; a loss heals and ends it - lose "continue"); final_lq18 / final_lq17 = MEWTWO and
-- MEW's last challenge on MT. BATTLE's crown after the HEART OF ORRE CREST. Species by the disc's species index (LegendGems).
local LV, MEWTWO_LV, MEW_LV = 70, 80, 75
local SP = {
  lq01 = 144, lq02 = 145, lq03 = 146, lq04 = 405, lq05 = 404, lq06 = 407, lq07 = 408, lq08 = 249, lq09 = 406,
  lq10 = 401, lq11 = 402, lq12 = 403, lq13 = 409, lq14 = 410, lq15 = 251, lq16 = 250, lq17 = 151, lq18 = 150,
}
local ORDER = { "lq01", "lq02", "lq03", "lq04", "lq05", "lq06", "lq07", "lq08", "lq09", "lq10", "lq11", "lq12", "lq13", "lq14", "lq15", "lq16", "lq17", "lq18" }
local tables = {}
for _, lq in ipairs(ORDER) do
  tables[#tables + 1] = { id = "spirit_" .. lq, method = "script", catchable = false, flee = false, lose = "continue",
    mons = { { species = SP[lq], min = LV, max = LV, weight = 1 } } }
end
tables[#tables + 1] = { id = "final_lq18", method = "script", catchable = false, flee = false, lose = "continue",
  mons = { { species = SP.lq18, min = MEWTWO_LV, max = MEWTWO_LV, weight = 1 } } }
tables[#tables + 1] = { id = "final_lq17", method = "script", catchable = false, flee = false, lose = "continue",
  mons = { { species = SP.lq17, min = MEW_LV, max = MEW_LV, weight = 1 } } }
return { kind = "encounters", ns = "gems2", tables = tables }
