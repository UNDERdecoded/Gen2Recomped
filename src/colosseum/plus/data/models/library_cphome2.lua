-- COLOSSEUM+ asset library (CPLUS-HOMECOMING-2, 2026-12-27, "-- cphome2"): THE EIGHTEEN LEGENDARY GEMS. Made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_cphome2.py (seeded; no disc data). Per gem: lib_cph2_<key> (high LOD),
-- lib_cph2_<key>_lo (low LOD) and lib_cph2_<key>_aura (its elemental mote ring). Drawn by plus/legends/GemView: the gem
-- spinning and bobbing over its capture spot (instead of the plain sparkle), and in the get-item scene. Materials named
-- *_glow / *_vein are drawn unlit (PlusModelImport), *_shell see-through.
local KEYS = {
  { "rime", "RIME GEM (ARTICUNO): ice-shard cluster on a snowflake" }, { "storm", "STORM GEM (ZAPDOS): jagged lightning bolt" },
  { "ember", "EMBER GEM (MOLTRES): flame teardrop with flame tongues" }, { "magma", "MAGMA GEM (GROUDON): basalt chunk, lava veins, ruby heart" },
  { "tide", "TIDE GEM (KYOGRE): deep-blue water teardrop, water veins" }, { "eon_rose", "ROSE EON GEM (LATIAS): red / white eon drop" },
  { "eon_azure", "AZURE EON GEM (LATIOS): blue / white eon drop" }, { "silver", "SILVER GEM (LUGIA): silver feather crystal" },
  { "sky", "SKY GEM (RAYQUAZA): twisted jade spiral, yellow rings" }, { "boulder", "BOULDER GEM (REGIROCK): rough boulder, amber dots" },
  { "glacier", "GLACIER GEM (REGICE): ice brilliant, yellow dots" }, { "iron", "IRON GEM (REGISTEEL): steel step-cut, red dots" },
  { "wish", "WISH GEM (JIRACHI): gold star, wish tags" }, { "meteor", "METEOR GEM (DEOXYS): violet core in a DNA helix" },
  { "time", "TIME GEM (CELEBI): green leaf crystal, time-dew" }, { "rainbow", "RAINBOW GEM (HO-OH): rainbow prism, flame crest" },
  { "gene", "GENE GEM (MEW): pink gene bubble, Mew's tail" }, { "psyche", "PSYCHE GEM (MEWTWO): lavender shell, dark core, tail" },
}
local list = {}
for _, k in ipairs(KEYS) do
  local id = "lib_cph2_" .. k[1]
  list[#list + 1] = { id = id, file = "models/" .. id .. ".glb", title = "LIB-CPH2: " .. k[2] }
  list[#list + 1] = { id = id .. "_lo", file = "models/" .. id .. "_lo.glb", title = "LIB-CPH2: " .. k[2] .. " (low LOD)" }
  list[#list + 1] = { id = id .. "_aura", file = "models/" .. id .. "_aura.glb", title = "LIB-CPH2: " .. k[2] .. " - elemental aura" }
end
return { kind = "models", list = list }
