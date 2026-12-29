-- Regression (2026-10-15): talking across a counter in Adventure Red (the nurse, mart clerks).
-- The importer finds the counter behaviour by counting which byte people stand behind; Adventure Red
-- imports too few maps for that vote, so its tilesets carried no counterTiles and A did nothing at a
-- Pokemon Center. The behaviour is FireRed's own MB_COUNTER (0x80), the same byte FireRed's cache names.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data');Data:load()
local checks=0
local function check(ok,msg) assert(ok,'FAIL '..msg);checks=checks+1;print('PASS '..msg) end

local function has(list,v) for _,c in ipairs(list or {}) do if c==v then return true end end return false end

local pairsSeen,missing=0,{}
for id,ts in pairs(Data.tilesets or {}) do
  if type(ts)=='table' and ts.collision then
    pairsSeen=pairsSeen+1
    if not has(ts.counterTiles,0x80) then missing[#missing+1]=tostring(id) end
  end
end
check(pairsSeen>0,'Adventure Red has tileset pairs to check ('..pairsSeen..')')
check(#missing==0,'every tileset pair lists the counter behaviour 0x80 (missing: '..table.concat(missing,',')..')')
local center=Data.tilesets['TILESET_02D4BB4_02D4BE4']
check(center and has(center.counterTiles,0x80),'the Pokemon Center tileset (N09, N03) answers counter tiles')
print(('ALL %d CHECKS PASSED (counter tiles)'):format(checks))
