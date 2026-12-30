-- COLOSSEUM+ asset library (CPLUS-CUTMODELS-1, 2026-12-29, "-- cpcmod1"): THE CUTSCENE KIT, PASS 9 - ORIGINAL models for the
-- post-credits montage's worst-scoring props, drawn by intro/CpcWorld.lua (W.CUT9; not room catalog pieces). USER 2026-12-29:
-- "also lets make sure the models in the cutscene are revamped as well". Made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_cpcmod1.py (seeded; no disc data). A model over 48 KB is written as parts
-- (name, name_b, name_c ...) at the same origin; "_trim" = its metalwork, "_glow" = its lit faces, "_lod" = the phone preset.
local L = { kind = "models", list = {} }
local function add(stem, n, title)
  for i = 1, n do
    local id = stem .. (i > 1 and ("_" .. ("bcdefgh"):sub(i - 1, i - 1)) or "") .. "_cpw9"
    L.list[#L.list + 1] = { id = id, file = "models/" .. id .. ".glb", title = "LIB-CPCMOD1: " .. title .. (n > 1 and (" - part " .. i) or "") }
  end
end
add("lib_netlauncher", 8, "the hunters' net launcher (outriggers, turntable, yoke, finned barrel, net drum, power box, sensor)")
add("lib_netlauncher_glow", 1, "net launcher - lamps")
add("lib_netlauncher_lod", 3, "net launcher, phone model")
add("lib_netlauncher_lod_glow", 1, "net launcher, phone model - lamps")
add("lib_carrier", 6, "the hunters' carrier (plated belly, keels, trench, deck tiers)")
add("lib_carrier_trim", 7, "carrier - rim, nacelles, bay collar, cannon, fins")
add("lib_carrier_glow", 4, "carrier - lamps, engines, canopy")
add("lib_carrier_lod", 2, "carrier, phone model")
add("lib_carrier_lod_trim", 3, "carrier, phone model - metalwork")
add("lib_carrier_lod_glow", 2, "carrier, phone model - lamps")
add("lib_telescope", 2, "pier telescope (turned pier, equatorial head, brass-banded tube, focuser, finder)")
add("lib_telescope_lod", 1, "pier telescope, phone model")
add("lib_vaultdoor", 4, "the REGI vaults' portal (bonded jambs, chevron lintel, panelled leaves with sockets round the lit dots)")
add("lib_vaultdoor_lod", 1, "vault portal, phone model")
add("lib_vaultplinth", 4, "the REGI vaults' plinth (moulded drum, buttresses, fitted slabs)")
add("lib_vaultplinth_lod", 1, "vault plinth, phone model")
add("lib_summitgate", 6, "the summit gate (lacquered posts, curved tiled beam, twisted rope, sun plaque)")
add("lib_summitgate_lod", 2, "summit gate, phone model")
add("lib_summitbanner_a", 1, "summit banner, red")
add("lib_summitbanner_a_lod", 1, "summit banner, red, phone model")
add("lib_summitbanner_b", 1, "summit banner, gold")
add("lib_summitbanner_b_lod", 1, "summit banner, gold, phone model")
add("lib_stonelantern", 1, "summit stone lantern")
add("lib_stonelantern_glow", 1, "summit stone lantern - panes")
add("lib_stonelantern_lod", 1, "summit stone lantern, phone model")
add("lib_stonelantern_lod_glow", 1, "summit stone lantern, phone model - panes")
add("lib_summitstage", 4, "the summit stage (ring-laid slabs, inlaid band, sun centre)")
add("lib_summitstage_lod", 2, "summit stage, phone model")
return L
