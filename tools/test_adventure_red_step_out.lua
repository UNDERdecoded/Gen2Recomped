-- Walking out of a door on arrival: the map's frame table waits for that step, and never for good.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local OW=require('src.world.OverworldController')
local checks=0
local function ok(c,m) assert(c,'FAIL '..m); checks=checks+1; print('PASS '..m) end
local s={}
ok(not OW.stillSteppingOut(s),'no step: the scripts are asked at once')
s.steppingOut=60; ok(OW.stillSteppingOut(s),'the step holds them')
s.steppingOut=nil; ok(not OW.stillSteppingOut(s),'the landed step lets them go')
s.steppingOut=60; local n=0; while OW.stillSteppingOut(s) and n<500 do n=n+1 end
ok(n<=60,'a step that never lands lets them go too ('..n..')')
local function at(beh,warp,out) return OW.isDoorStep({steppingOut=out,map={cellBehaviour=function() return beh end,warpAtCell=function() return warp end}},3,4) end
ok(at(0x69,{},nil),'the walk onto a warp door is no counted step')
ok(at(0,nil,60),'nor is the walk out of one')
ok(not at(0,nil,nil),'an ordinary step counts')
ok(not at(0x69,nil,nil),'and so does a door tile that leads nowhere')
print(('PASS step out: %d checks'):format(checks))
