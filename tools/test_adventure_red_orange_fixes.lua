-- Adventure Red: the Fishing Rod's roll, the bag menu's labels, the blimp door's order, HM08 Dive, and Orange closed for players.
package.path = './?.lua;./?/init.lua;' .. package.path
local GameVersion = require('src.core.GameVersion')
local which = 'adventure_red'; GameVersion.get = function() return which end
local n = 0; local function ok(c, m) assert(c, 'FAIL ' .. m); n = n + 1; print('ok ' .. m) end
local F = require('src.world.ArFishing')
ok(F.isRod('FISHING_ROD') and not F.isRod('OLD_ROD'), 'only the Fishing Rod')
which = 'firered'; ok(not F.isRod('FISHING_ROD') and not F.active(), 'not in FireRed'); which = 'adventure_red'
local E = require('src.world.Encounter')
local slots = {}; for i = 1, 10 do slots[i] = { species = i == 10 and 0 or 'S' .. i, min = i, max = i } end
E.forMap = function() return { fish = { rodSpan = 100, slots = slots, rods = { SUPER_ROD = { first = 6, buckets = { 40, 80, 95, 99, 100 } } } } } end
E.fromSlot = function(s) return s.species end
local data = { pokemon = {} }; for i = 1, 9 do data.pokemon['S' .. i] = {} end
local function cast(bite, r) local k = 0; return F.roll(data, {}, 'X', {}, function() k = k + 1; return k == 1 and bite or r end) end
ok(cast(1, 0) == nil, 'half of the casts bite nothing')
ok(cast(0, 0) == 'S6' and cast(0, 39) == 'S6' and cast(0, 40) == 'S7' and cast(0, 80) == 'S8' and cast(0, 95) == 'S9', 'slots 6 to 9 by their odds')
ok(cast(0, 99) == nil, 'an empty slot bites nothing')
local function text(p) local f = assert(io.open(p, 'rb')); local s = f:read('*a'); f:close(); return s end
ok(text('src/world/OverworldController.lua'):find('(not warpFirst or GameVersion.get() == "adventure_red") and hooks and hooks.onStep', 1, true), 'the blimp door asks its script before the warp')
ok(text('src/import/RomExtractorGen3.lua'):find('labels[i]:upper()', 1, true), 'bag labels are compared in capitals')
ok(not require('src.world.AdventureRedJournal').ORANGE_READY, 'the Orange saga is closed for players')
-- HM08 DIVE: the patch under the player decides, down on deep water and up from a light patch
local Map = require('src.world.Map')
local sea = setmetatable({ tileset = { divePatches = '012' }, def = { width = 3, height = 1 } }, { __index = Map })
sea.blockAt = function(_, x) return x end; sea.inBounds = function(_, x, y) return x >= 0 and x < 3 and y == 0 end
ok(sea:divePatch(0, 0) == nil and sea:divePatch(1, 0) == 'dive' and sea:divePatch(2, 0) == 'emerge' and sea:divePatch(3, 0) == nil, 'deep and light patches')
sea.tileset = {}; ok(sea:divePatch(1, 0) == nil, 'no patches in a tileset without them')
local src = text('src/world/OverworldController.lua')
ok(src:find('if not under and patch == "dive" and me.surfing and links.dive', 1, true) and src:find('if under and patch == "emerge" and links.emerge', 1, true), 'down only from the surface, up only from the sea floor')
ok(src:find('Game.save.inventory or {}).HM08', 1, true), 'HM08 in the bag is what it takes')
print('ALL PASS ' .. n)
