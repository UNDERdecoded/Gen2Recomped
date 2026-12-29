-- tools/test_adventure_red_sheet_evict.lua -- a loaded map whose tile sheets were evicted from the bounded cache fetches them again
-- before drawing. (Crash: Cerulean -> Route 5 at sunset with voxel on, "Cannot use object after it has been released".)
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub'); require('src.core.GameVersion').set('adventure_red')
local TR=require('src.render.TileRenderer')
local dropped=0; local function batch() return {release=function() dropped=dropped+1 end} end
local fresh, asked={bottom={},top={}}, nil
local real=TR.gen3SheetsFor
TR.gen3SheetsFor=function(_,_,_,lighting) asked=lighting; return fresh end
local r=setmetatable({map={tileset={id='T'}},data={},gen3={released=true},gen3Lighting='sunset',winBatch=batch(),winBatchTop=batch(),borderFill=batch(),win={}},{__index=TR})
r:keepGen3Sheets()
assert(r.gen3==fresh and asked=='sunset','FAIL the evicted pair was not fetched again at the same light')
assert(dropped==3 and not r.winBatch and not r.win and not r.borderFill,'FAIL batches of the old pair kept')
asked=nil; r:keepGen3Sheets(); assert(asked==nil,'FAIL a live pair must not be fetched again')
TR.gen3SheetsFor=real
print('PASS evicted tile sheets are fetched again')
