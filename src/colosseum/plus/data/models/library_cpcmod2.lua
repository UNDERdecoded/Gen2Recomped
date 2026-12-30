-- COLOSSEUM+ asset library (CPLUS-CUTMODELS-2, 2026-12-29, "-- cpcmod2"): THE CUTSCENE KIT, PASS 10 - ORIGINAL models for the
-- post-credits montage's places, drawn by intro/CpcWorld.lua (W.CUT10; not room catalog pieces). USER 2026-12-29:
-- "also lets make sure the models in the cutscene are revamped as well". Made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_cpcmod2.py (seeded; no disc data). A model over 48 KB is written as parts
-- (name, name_b, name_c ...) at the same origin; "_trim" = its metalwork, "_glow" = its lit faces, "_lod" = the phone preset.
-- The same script's room pieces (lib_aerie_*_cc2) are listed in library_cpintro4, the room-sized perches in library_cpplaces1.
local L = { kind = "models", list = {} }
local function add(stem, n, title)
  for i = 1, n do
    local id = stem .. (i > 1 and ("_" .. ("bcdefgh"):sub(i - 1, i - 1)) or "") .. "_cpw8"
    L.list[#L.list + 1] = { id = id, file = "models/" .. id .. ".glb", title = "LIB-CPCMOD2: " .. title .. (n > 1 and (" - part " .. i) or "") }
  end
end
-- each: { stem, title, parts, trim parts, glow parts, LOD parts, LOD trim parts, LOD glow parts }
for _, m in ipairs({
  { "lib_perch", "the storm / fire birds' perch rock (jointed, ledged, fallen blocks)", 1, 0, 0, 1, 0, 0 },
  { "lib_perch_snow", "ARTICUNO's perch rock under a wind-ribbed snow cap", 1, 0, 0, 1, 0, 0 },
  { "lib_perch_storm", "the perch in dark storm slate (THE THREE CROWNS)", 1, 0, 0, 1, 0, 0 },
  { "lib_perch_ember", "the perch in scorched basalt (THE THREE CROWNS)", 1, 0, 0, 1, 0, 0 },
  { "lib_seastack_a", "sea stack, wave-cut foot", 2, 0, 0, 1, 0, 0 },
  { "lib_seastack_b", "sea stack with a shorter neighbour", 2, 0, 0, 1, 0, 0 },
  { "lib_seastack_c", "sea stack, slender", 2, 0, 0, 1, 0, 0 },
  { "lib_mesa_a", "butte on a wide apron, scrub on top", 2, 0, 0, 1, 0, 0 },
  { "lib_mesa_b", "butte, long and narrow", 2, 0, 0, 1, 0, 0 },
  { "lib_skycrown", "RAYQUAZA's spire: the paved crown (parapet, arches, jade ring, shackles)", 7, 2, 1, 4, 1, 1 },
  { "lib_skytier", "RAYQUAZA's spire: a tier of the pillar (pilasters, bosses, cornice)", 3, 0, 0, 1, 0, 0 },
  { "lib_skyserpent", "RAYQUAZA's spire: the carved serpent", 2, 0, 0, 1, 0, 0 },
  { "lib_meteor", "DEOXYS' meteorite (thumb-printed crust, split seams)", 1, 0, 1, 1, 0, 1 },
  { "lib_starshard_a", "violet crystal cluster A (drawn lit)", 1, 0, 0, 1, 0, 0 },
  { "lib_starshard_b", "violet crystal cluster B (drawn lit)", 1, 0, 0, 1, 0, 0 },
  { "lib_obsdome", "the observatory (ribbed dome, open shutter, great telescope)", 2, 1, 1, 1, 1, 1 },
  { "lib_obsrail", "the observatory's railing, 28 units", 1, 0, 0, 1, 0, 0 },
  { "lib_freighter_stern", "LATIOS' freighter, stern half (deckhouse, hatches, derricks, torn decks)", 2, 4, 1, 1, 1, 1 },
  { "lib_freighter_bow", "LATIOS' freighter, bow half (forecastle, anchors)", 2, 3, 1, 1, 1, 1 },
  { "lib_seacan_a", "spilled container, shut", 1, 0, 0, 1, 0, 0 },
  { "lib_seacan_b", "spilled container, a door open", 1, 0, 0, 1, 0, 0 },
  { "lib_lavavent", "MOLTRES' smoking vent (crusted cone, open throat)", 1, 0, 0, 1, 0, 0 },
  { "lib_ventplume", "the vents' rolling smoke", 1, 0, 0, 1, 0, 0 },
  { "lib_springstone", "SUICUNE's spring stone (carved ripples, moss)", 3, 0, 1, 1, 0, 1 },
}) do
  add(m[1], m[3], m[2]); add(m[1] .. "_trim", m[4], m[2] .. ", metalwork"); add(m[1] .. "_glow", m[5], m[2] .. ", lit faces")
  add(m[1] .. "_lod", m[6], m[2] .. ", phone model"); add(m[1] .. "_lod_trim", m[7], m[2] .. ", phone model, metalwork"); add(m[1] .. "_lod_glow", m[8], m[2] .. ", phone model, lit faces")
end
return L
