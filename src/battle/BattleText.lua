-- The enemy-name prefix and, for Adventure Red, the cartridge's own battle
-- message wording.
--
-- Every battle module spells the enemy as "<prefix><nickname>".  The engine's
-- prefix is pokered's "Enemy ".  Adventure Red prints FireRed's two prefixes
-- out of its own ROM -- "Wild " in a wild battle, "Foe " against a trainer --
-- and edits several messages ("Exp. Points", "Pokémon", "about to use X.",
-- "Player defeated").  The strings are imported by RomExtractorGen3:
-- extractAdventureRedBattleStrings; this module only routes them.  Other
-- games are unchanged.

local BattleText = {}

local prefix = "Enemy "

local function arStrings(data)
  if require("src.core.GameVersion").get() ~= "adventure_red" then return nil end
  return data and data.constants and data.constants.adventureRedBattleStrings
end

-- Called when a battle starts; fixes the prefix for its whole duration.
function BattleText.begin(battle)
  prefix = "Enemy "
  local t = arStrings(battle and battle.data)
  if t and t.wildPrefix and t.foePrefix then
    prefix = (battle.kind == "wild") and t.wildPrefix or t.foePrefix
  end
end

function BattleText.enemyPrefix()
  return prefix
end

function BattleText.displayName(b)
  return b.isPlayer and b.name or (prefix .. b.name)
end

-- ENGINE SOURCE -> CARTRIDGE TEXT.  Each entry names the engine's English
-- source (the Strings catalog key, with its argument order) and builds the
-- same-arity format string from the ROM text: {Bxx} buffers become %s/%d in
-- the engine's argument order.  A trailing ROM page break is the engine's own
-- wait-for-A and is dropped.  Only messages checked against the cartridge are
-- listed; anything else keeps the engine wording.
local function rom(t, id) return t.strings and t.strings[id] end
local function trim(text) return text and (text:gsub("\f$", "")) end
local function fill(text, map)
  if not text then return nil end
  local bad = false
  local out = text:gsub("{B(%x%x)}", function(code)
    local v = map[code:upper()]
    if v == nil then bad = true; return "" end
    return v
  end)
  if bad then return nil end
  return out
end
local function page(text, n)
  if not text then return nil end
  local parts = {}
  for part in (text .. "\f"):gmatch("(.-)\f") do parts[#parts + 1] = part end
  return parts[n]
end

BattleText.MAP = {
  -- 13: "{B00} gained{B01}\n{B30} Exp. Points!\p"
  ["%s gained\n%d EXP. Points!"] = function(t)
    return fill(trim(rom(t, 13)), { ["00"] = "%s", ["01"] = "", ["30"] = "%d" })
  end,
  ["%s gained\na boosted\v%d EXP. Points!"] = function(t)
    return fill(trim(rom(t, 13)), { ["00"] = "%s", ["01"] = t.boosted, ["30"] = "%d" })
  end,
  -- special 080D7650: "{B0F} used\n{B01}" (the code appends the move's "!").
  -- The engine shares this source with a trainer's item use; that message is
  -- not on the Chapter 1 route and is not yet checked against the cartridge.
  ["%s\nused %s!"] = function(t)
    local u = t.special and t.special.usedMove
    return u and fill(u, { ["0F"] = "%s", ["01"] = "%s!" })
  end,
  -- 222 / 221 / 217
  ["It's super\neffective!"] = function(t) return trim(rom(t, 222)) end,
  ["It's not very\neffective..."] = function(t) return trim(rom(t, 221)) end,
  ["Critical hit!"] = function(t) return trim(rom(t, 217)) end,
  -- 125: "{B0F} transformed\ninto {B00}!"
  ["%s\ntransformed into\n%s!"] = function(t)
    return fill(trim(rom(t, 125)), { ["0F"] = "%s", ["00"] = "%s" })
  end,
  -- 282: "{B1C} {B1D} is\nabout to use {B01}.\pWill {B23} change\nPokémon?"
  -- One ROM string, two engine messages; class + name are one engine arg.
  ["%s is\nabout to use\v%s!"] = function(t)
    local first = page(rom(t, 282), 1)
    return first and fill((first:gsub("{B1C} {B1D}", "{B1C}")),
                          { ["1C"] = "%s", ["01"] = "%s" })
  end,
  ["Will %s\nchange POKéMON?"] = function(t)
    return fill(page(rom(t, 282), 2), { ["23"] = "%s" })
  end,
  -- 14: "{B00} grew to\nLV. {B01}!" (native garden capture: "grew to LV. 6!")
  ["%s grew\nto level %d!"] = function(t)
    return fill(trim(rom(t, 14)), { ["00"] = "%s", ["01"] = "%d" })
  end,
  -- 42 / 48: residual damage ("X is hurt by poison!" in the native capture)
  ["%s's\nhurt by poison!"] = function(t)
    return fill(trim(rom(t, 42)), { ["0F"] = "%s" })
  end,
  ["%s's\nhurt by the burn!"] = function(t)
    return fill(trim(rom(t, 48)), { ["0F"] = "%s" })
  end,
  -- 321: "Player defeated\n{B1C} {B1D}!\p".  The patched cartridge prints the
  -- literal word "Player" (native capture of the first Grunt battle), so the
  -- engine's player-name argument is consumed without being printed.
  ["%s defeated\n%s!"] = function(t)
    local d = trim(rom(t, 321))
    d = d and d:gsub("{B1C} {B1D}", "{B1C}")
    local body = d and fill(d, { ["1C"] = "%s" })
    return body and ("%.0s" .. body)
  end,
}

-- A contact ability that inflicts a status is ONE line on the cartridge:
-- "{B13}'s {B1A}\npoisoned {B11}!" (native garden capture: "Wild Nidorino's
-- Poison Point poisoned AAAAAAAAAA!"), where the engine prints the ability
-- and the status separately.  Returns the pages to print, or nil to keep
-- the engine's two lines.
local CONTACT_STATUS = { PSN = 41, BRN = 47, SLP = 36, FRZ = 50, PAR = 56 }
function BattleText.contactStatusPages(data, status, holder, ability, victim)
  local t = arStrings(data)
  local id = CONTACT_STATUS[status]
  local text = t and id and rom(t, id)
  if not text then return nil end
  local pages = {}
  for part in (trim(text) .. "\f"):gmatch("(.-)\f") do
    local filled = fill(part, { ["13"] = holder, ["1A"] = ability, ["11"] = victim })
    if not filled then return nil end
    pages[#pages + 1] = filled
  end
  return pages
end

-- The cartridge's own ability name ("Poison Point"), or nil.
function BattleText.abilityName(data, id)
  if require("src.core.GameVersion").get() ~= "adventure_red" then return nil end
  local abilities = data and data.constants and data.constants.abilities
  local rec = abilities and abilities[id]
  return rec and rec.name or nil
end

-- Catalog entries for Strings: { [engine source] = cartridge format }.
function BattleText.catalog(data)
  local t = arStrings(data)
  if not (t and t.strings) then return nil end
  local out = {}
  for source, build in pairs(BattleText.MAP) do
    local ok, text = pcall(build, t)
    if ok and type(text) == "string" and text ~= "" then out[source] = text end
  end
  return out
end

return BattleText
