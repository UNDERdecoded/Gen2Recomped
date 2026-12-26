-- `setflag` on somebody's hide flag in a running scene leaves them standing (Green's fight in Saffron sets it first and
-- takes the four fighters away one by one); a map's setup script still hides at once, and so does plain FireRed.
package.path = "./?.lua;" .. package.path
local GameVersion = require("src.core.GameVersion")
local Commands = require("src.script.Commands")
local function hidden(version, setup)
  GameVersion.set(version); local n = 0
  local ow = { map = { def = { objects = { { index = 1, eventFlag = "FLAG_G3_01B1" }, { index = 2, eventFlag = "FLAG_G3_01B2" } } } }, syncObjectVisibility = function() n = n + 1 end }
  local ctx = { save = { flags = {} }, overworld = ow, mapSetup = setup }
  Commands.set_flag(ctx, "FLAG_G3_01B1"); assert(ctx.save.flags.FLAG_G3_01B1, "the flag itself is set"); local set = n
  Commands.clear_flag(ctx, "FLAG_G3_01B1"); return set, n - set
end
local a, b = hidden("adventure_red"); assert(a == 0 and b == 1, "a running scene")
a, b = hidden("adventure_red", true); assert(a == 1 and b == 1, "map setup")
a, b = hidden("firered"); assert(a == 1 and b == 1, "firered")
print("PASS adventure red scene flags")
