-- COLOSSEUM+ asset library (CPLUS-CUTMODELS-3, 2026-12-29, "-- cpcmod3"): THE CUTSCENE KIT, PASS 11 - ORIGINAL models for the
-- post-credits montage's places, drawn by intro/CpcWorld.lua + CpcPlaces11.lua (W.CUT11; not room catalog pieces). USER 2026-12-29:
-- "also lets make sure the models in the cutscene are revamped as well". Made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_cpcmod3.py (seeded; no disc data). "_glow" = its lit faces, "_lod" = the phone
-- preset and the far ones.
local L = { kind = "models", list = {} }
-- each: { stem, title, lit faces too }
for _, m in ipairs({
  { "lib_basalt_a", "GROUDON's basalt: a cluster of jointed columns A" },
  { "lib_basalt_b", "GROUDON's basalt: a cluster of jointed columns B" },
  { "lib_firecone", "the smoking mountain: gullies, torn crater, lava runnels", true },
  { "lib_seaarch", "KYOGRE's drowned arch: sea-cut beds, sponges, hanging weed" },
  { "lib_kelp_a", "kelp A" },
  { "lib_kelp_b", "kelp B" },
  { "lib_drowncol_a", "the drowned colonnade: a snapped fluted column" },
  { "lib_drowncol_b", "the drowned colonnade: a column with its capital" },
  { "lib_drowncol_c", "the drowned colonnade: fallen drums" },
  { "lib_seacrystal", "a cut crystal cluster on the sea bed (drawn lit)" },
  { "lib_seafan", "a ribbed sea fan" },
  { "lib_seacan_c", "LATIOS' container: dented, rusted, painted band" },
  { "lib_seacan_d", "LATIOS' container, a door open" },
  { "lib_henge_a", "RAIKOU's hewn stone, whole" },
  { "lib_henge_b", "RAIKOU's hewn stone, split" },
  { "lib_obsannex", "the observatory's annex with its small dome", true },
  { "lib_icefall_c", "REGICE's wall: a frozen fall A" },
  { "lib_icefall_d", "REGICE's wall: a frozen fall B" },
  { "lib_icecrate", "a hunters' crate caught in the ice" },
  { "lib_frostdrift", "wind-packed frost on the vault's floor" },
  { "lib_cavecol_a", "the vaults' flowstone pillar A" },
  { "lib_cavecol_b", "the vaults' flowstone pillar B" },
  { "lib_rubble_a", "REGIROCK's rockfall: split blocks A" },
  { "lib_rubble_b", "REGIROCK's rockfall: split blocks B" },
  { "lib_steelpanel", "REGISTEEL's wall bay: frame, plates, louvre, hazard foot" },
}) do
  for _, s in ipairs(m[3] and { "", "_glow", "_lod", "_lod_glow" } or { "", "_lod" }) do
    local id = m[1] .. s .. "_cpw7"
    L.list[#L.list + 1] = { id = id, file = "models/" .. id .. ".glb", title = "LIB-CPCMOD3: " .. m[2] .. (s:find("lod") and " (light)" or "") .. (s:find("glow") and " (lit faces)" or "") }
  end
end
return L
