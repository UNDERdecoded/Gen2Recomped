-- A FireRed ROM hack that is not the one supported release is told which release that is.
package.path = "./?.lua;" .. package.path
local RomImporter = require("src.import.RomImporter")
local function refuse(code, size)
  local said
  local data = ("\0"):rep(0xAC) .. code .. ("\0"):rep(64)
  local self = setmetatable({ _acknowledgeInterruptedImport = function() end, setError = function(_, message) said = message end }, RomImporter)
  self:startData(data, "rom.gba", nil, { hash = ("0"):rep(40), size = size })
  return said or ""
end
for _, size in ipairs({ 32 * 1024 * 1024, 33555563, 33555000 }) do
  local said = refuse("BPRE", size)
  assert(said:find("Beta 15 with Expansion Fix Patch C", 1, true), "a FireRed hack of " .. size .. " bytes: " .. said)
end
assert(not refuse("BPRE", 16 * 1024 * 1024):find("Beta 15", 1, true), "a FireRed of the ordinary size keeps its own message")
assert(not refuse("BPEE", 32 * 1024 * 1024):find("Beta 15", 1, true), "so does an Emerald hack")
print("Adventure Red ROM message: PASS")
