-- Which battle rules Adventure Red uses: Generation Three's, unless the player picked others in the options.
local GameVersion = require("src.core.GameVersion"); local D = require("src.battle.RulesetDefaults")
local real, failed = GameVersion.get, false
local function check(what, ok) print((ok and "ok   " or "FAIL ") .. what); failed = failed or not ok end
local function rules(version, options)
  GameVersion.get = function() return version end
  local game = { save = { options = options }, data = { constants = {} } }
  local id = D.chosen(game) or D.defaultFor(game); GameVersion.get = real; return id
end
check("a new save's stamp is not a choice", rules("adventure_red", { ruleset = "gen1_faithful" }) == "gen3_emerald")
check("a picked rule set stays", rules("adventure_red", { ruleset = "gen1_faithful", rulesetChosen = true }) == "gen1_faithful")
check("another rule set is always a choice", rules("adventure_red", { ruleset = "modern_clean" }) == "modern_clean")
check("no options at all", rules("adventure_red", nil) == "gen3_emerald")
check("plain FireRed is left as it was", rules("firered", { ruleset = "gen1_faithful" }) == "gen1_faithful")
check("the rules thaw ice one turn in five", require("src.battle.rulesets.gen3_emerald").freezeThawOneIn == 5)
if failed then error("ruleset test failed") end
print("PASS ruleset: 6 checks")
