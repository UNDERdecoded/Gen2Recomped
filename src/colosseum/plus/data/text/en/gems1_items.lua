-- COLOSSEUM+ CPLUS-GEMS-1 (-- cpgems1): the eighteen signature CHARMS from the RESONANCE ALTAR + the HEART OF ORRE CREST
-- (ns "items"; KEY ITEMS rows 0x7EC2-0x7ED4 from plus/legends/GemCrafts). Original wording.
local T = {
  kind = "text", lang = "en", ns = "items",
  lines = {
    gem_crest_name = "HEART CREST",
    gem_crest_desc = "THE HEART OF ORRE CREST: eighteen legendary lights folded into one. Every gem that made it is still yours.",
  },
}
local C = {
  { "rime", "ARTICUNO", "ICE / FLYING" }, { "storm", "ZAPDOS", "ELECTRIC / FLYING" }, { "ember", "MOLTRES", "FIRE / FLYING" },
  { "magma", "GROUDON", "GROUND" }, { "tide", "KYOGRE", "WATER" }, { "eon_rose", "LATIAS", "DRAGON / PSYCHIC" },
  { "eon_azure", "LATIOS", "DRAGON / PSYCHIC" }, { "silver", "LUGIA", "PSYCHIC / FLYING" }, { "sky", "RAYQUAZA", "DRAGON / FLYING" },
  { "boulder", "REGIROCK", "ROCK" }, { "glacier", "REGICE", "ICE" }, { "iron", "REGISTEEL", "STEEL" }, { "wish", "JIRACHI", "STEEL / PSYCHIC" },
  { "meteor", "DEOXYS", "PSYCHIC" }, { "time", "CELEBI", "PSYCHIC / GRASS" }, { "rainbow", "HO-OH", "FIRE / FLYING" },
  { "gene", "MEW", "PSYCHIC" }, { "psyche", "MEWTWO", "PSYCHIC" },
}
for _, c in ipairs(C) do
  T.lines["charm_" .. c[1] .. "_name"] = c[2] .. " CHARM"
  T.lines["charm_" .. c[1] .. "_desc"] = ("From the Resonance Altar. When %s battles for you, its %s moves strike 20%% harder. Takes no held-item slot."):format(c[2], c[3])
end
return T
