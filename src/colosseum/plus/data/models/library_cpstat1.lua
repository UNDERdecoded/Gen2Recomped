-- COLOSSEUM+ asset library (CPLUS-STATUES-1, 2026-12-26, "-- cpstat1"): ORIGINAL statue PEDESTALS. Made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_cpstat1.py (seeded; no disc data). Used through assets/catalog/statues.lua by
-- plus/statue (StatueLink places them in the significant rooms; StatueField puts the player's own disc POKeMON on top at run
-- time with a statue material - plus/statue/StatueMat) and by the ORRE OUTPOSTS' DECOR chips (plus/statue/StatueDecor).
local list = {}
local FAMS = {
  { "stone", "carved granite" }, { "marble", "polished marble, gold line" }, { "bronze", "patinated bronze, bolt rings" },
  { "steel", "brushed steel, bolt rings" }, { "gold", "gilded, crown trim, rubies" }, { "sand", "Orre sandstone, eroded, sand drift" },
  { "ice", "frosted ice, icicles, frost crystals" }, { "crystal", "faceted violet crystal, shards" },
  { "obsidian", "volcanic glass, lava seams, embers" }, { "wood", "planked wood, iron bands" }, { "alloy", "Cipher sci-fi alloy, cyan light rings, vents" },
}
local SHAPES = { round = "moulded round drum", square = "rounded-square plinth", tiered = "three stepped tiers", ruin = "broken ruin (fallen corner, cracks, rubble)" }
local CPM7 = { marble_round = true, ice_round = true, crystal_tiered = true, bronze_round = true, bronze_square = true, alloy_tiered = true, sand_ruin = true, stone_ruin = true } -- cpmodel7: the eight the rooms use, re-made (files *_cpm7.glb)
local RUINS = { stone = true, marble = true, sand = true, crystal = true, obsidian = true }
for _, fm in ipairs(FAMS) do
  for _, sh in ipairs({ "round", "square", "tiered", "ruin" }) do
    if sh ~= "ruin" or RUINS[fm[1]] then
      local id = "lib_cps1_" .. fm[1] .. "_" .. sh
      list[#list + 1] = { id = id, file = "models/" .. id .. ((fm[1] == "steel" and sh ~= "ruin") and "_cpm2" or CPM7[fm[1] .. "_" .. sh] and "_cpm7" --[[ cpmodel7 ]] or "") .. ".glb", --[[ cpmodel2: the three steel ones with a picture of their own (the plain grey one was refused as a disc match) ]] title = "LIB-CPS1: statue pedestal, " .. fm[2] .. ", " .. SHAPES[sh] .. " (front plaque)" }
    end
  end
end
list[#list + 1] = { id = "lib_cps1_brazier", file = "models/lib_cps1_brazier_ms5.glb", title = "LIB-CPS1: bronze tripod fire bowl, burning" }
list[#list + 1] = { id = "lib_cps1_lightpost", file = "models/lib_cps1_lightpost_ms6.glb", title = "LIB-CPS1: stone post with a glowing crystal lantern" }
return { kind = "models", list = list }
