-- the flashbacks' byte 0x02036E28 becomes a tint that waits for the next map load; other addresses and plain FireRed ignore it
package.path = "./?.lua;" .. package.path
local GameVersion = require("src.core.GameVersion")
require("src.script.Gen3Commands"); local Commands = require("src.script.Commands"); local VM = require("src.script.Gen3ScriptVM")
local ow = { fieldTint = 0 }
Commands.g3_field_tint({ overworld = ow }, 2); assert(ow.fieldTintNext == 2 and ow.fieldTint == 0, "waits for the map load")
Commands.g3_field_tint({ overworld = ow }, 0); assert(ow.fieldTintNext == 0)
local src = assert(io.open("src/world/OverworldController.lua", "rb")):read("*a"):gsub("\r\n", "\n")
assert(src:find("function OverworldState:setMap%(mapId, x, y, facing, opts%)\n  self.fieldTint = self.fieldTintNext"), "taken over by the map load")
local vm = assert(io.open("src/script/Gen3ScriptVM.lua", "rb")):read("*a"):gsub("\r\n", "\n")
local body = assert(vm:match("L%.writebytetoaddr = (function%(ir, s%).-\nend)\n"))
local out; local f = assert(loadstring("return " .. body)); setfenv(f, setmetatable({ emit = function(_, row) out = row end }, { __index = _G })); f = f()
local function lower(version, value, at) GameVersion.set(version); out = nil; f({ "writebytetoaddr", value, at }, {}); return out and out[1], out and out[2] end
local a, v = lower("adventure_red", 1, 0x02036E28); assert(a == "g3_field_tint" and v == 1)
assert(lower("adventure_red", 4, 0x02036E35) == "g3_copy_dir"); assert(lower("adventure_red", 1, 0x02036E00) == nil); assert(lower("firered", 1, 0x02036E28) == nil)
print("PASS adventure red field tint")
