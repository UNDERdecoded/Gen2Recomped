-- removeobject on somebody out of sight does nothing (their hide flag stays clear), and a floor script does not run on arrival.
package.path = "./?.lua;" .. package.path
local GameVersion = require("src.core.GameVersion")
require("src.script.Gen3Commands"); local Commands = require("src.script.Commands")
local src = assert(io.open("src/world/OverworldController.lua", "rb")):read("*a"):gsub("\r\n", "\n")
local G = { save = {} }
local function method(name, args)
  local body = assert(src:match("\nfunction OverworldState:" .. name .. "%(" .. args .. "%)\n(.-)\nend\n"), name)
  local f = assert(loadstring("return function(self, " .. (args == "" and "_" or args) .. ")\n" .. body .. "\nend")); setfenv(f, setmetatable({ Game = G }, { __index = _G })); return f()
end
local outOfSight, drop = method("outOfSight", "npc, obj"), method("dropHeldOutOfSight", "")
local function remove(version, px, py, spawned, nx, ny)
  GameVersion.set(version)
  local obj = { index = 1, x = 24, y = 19, eventFlag = "FLAG_G3_01C4" }
  local npc = { cellX = nx or 24, cellY = ny or 19 }
  local ow = { player = { cellX = px, cellY = py }, map = { id = "MAP_T", def = { objects = { obj } } }, scriptMoves = {},
    npcByIndex = function() return npc end, syncObjectVisibility = function() end, outOfSight = outOfSight }
  local save = { flags = {}, gen3Spawned = spawned and { MAP_T = { true } } or nil }
  Commands.g3_hide_object({ save = save, overworld = ow, mapId = "MAP_T", game = { data = {} } }, 1)
  return save.flags.FLAG_G3_01C4 == true
end
assert(not remove("adventure_red", 29, 7), "12 cells away: untouched")
assert(remove("adventure_red", 24, 12), "in sight: hidden")
assert(remove("adventure_red", 24, 26) and not remove("adventure_red", 24, 27), "seven cells up, not eight")
assert(remove("adventure_red", 29, 7, true), "put there by addobject: hidden")
assert(remove("adventure_red", 29, 7, false, 28, 8), "walked into sight: hidden")
assert(remove("firered", 29, 7), "firered as before")
-- a hide flag set by a scene: out of sight goes at once, in sight only when Red has walked away
GameVersion.set("adventure_red")
local far, near, gone = { index = 1, x = 27, y = 42, eventFlag = "FLAG_G3_04AD" }, { index = 2, x = 30, y = 27, eventFlag = "FLAG_G3_04AD" }, {}
G.save = { flags = {}, gen3Spawned = { M = { true, true } } }
local w = { map = { id = "M", def = { objects = { far, near } } }, player = { cellX = 33, cellY = 27 }, outOfSight = outOfSight, dropHeldOutOfSight = drop,
  npcByIndex = function(_, i) return not gone[i] and { cellX = ({ far, near })[i].x, cellY = ({ far, near })[i].y } or nil end, syncObjectVisibility = function(_, o) gone[o.index] = true end }
Commands.set_flag({ save = G.save, overworld = w }, "FLAG_G3_04AD"); assert(gone[1] and not gone[2], "only the one out of sight")
assert(G.save.gen3Spawned.M[1] == nil and G.save.gen3Spawned.M[2]); w.player.cellX = 45; w:dropHeldOutOfSight(); assert(gone[2], "gone once Red is away")
local body = assert(src:match("\nfunction OverworldState:checkCoordEventHere%(again%)\n(.-)\nend\n"))
local fired = 0
local env = { mapScripts = { get = function() return { onStep = function() fired = fired + 1 return true end } end }, Game = {}, tostring = tostring }
local check = assert(loadstring("return function(self, again)\n" .. body .. "\nend")); setfenv(check, setmetatable(env, { __index = _G })); check = check()
local s = { map = { id = "M" }, player = { cellX = 3, cellY = 5 }, arrivedOn = "M:3,5" }
check(s, true); assert(fired == 0, "asleep on arrival"); s.player.cellY = 6; check(s, true); assert(fired == 1); s.player.cellY = 5; check(s, true); assert(fired == 2, "awake after a step away")
print("PASS adventure red out of sight")
