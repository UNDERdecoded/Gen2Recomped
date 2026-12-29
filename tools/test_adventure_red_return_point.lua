-- Where a lost fight leads: the point the hack's scripts write into VARs 0x405A-0x405C, and for Teleport the door of that building.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
local GV=require('src.core.GameVersion'); GV.set('adventure_red')
local Game=require('src.core.Game')
local OW=require('src.world.OverworldController')
local function hand(f,name,v,seen)   -- the module gets Game on enter; the test hands it over
  seen=seen or {}; if seen[f] then return end; seen[f]=true
  for i=1,60 do local n,u=debug.getupvalue(f,i); if not n then break end
    if n==name then debug.setupvalue(f,i,v) elseif type(u)=='function' then hand(u,name,v,seen) end end
end
hand(OW.healPoint,'Game',Game)
local checks=0
local function ok(c,m) assert(c,'FAIL '..m); checks=checks+1; print('PASS '..m) end
local home={index=1,map='MAP_G03_N00',x=15,y=15,respawn={map='MAP_G04_N00',x=8,y=5}}
Game.data={constants={gen3HealLocations={home},gen3DefaultRespawnIndex=1},field={},maps={
  MAP_G11_N05={mapType='INDOOR',outdoor=false,warps={{x=8,y=22,destMap='MAP_G03_N07',destWarp=7}}},
  MAP_G03_N07={mapType='CITY',outdoor=true,warps={[7]={x=34,y=18}}}}}
Game.save={gen3Vars={},gen3RespawnIndex=1}
local h=OW.healPoint({},true); ok(h.map=='MAP_G04_N00' and h.x==8,'nothing written yet: home')
Game.save.gen3Vars={[0x405A]=0x50B,[0x405B]=8,[0x405C]=15}; Game.save.gen3RespawnIndex=10
h=OW.healPoint({},true); ok(h.map=='MAP_G11_N05' and h.x==8 and h.y==15,'a loss wakes up in the Fuchsia Center')
h=OW.healPoint({}); ok(h.map=='MAP_G03_N07' and h.x==34 and h.y==19,'Teleport lands in front of its door')
Game.save.gen3Vars[0x405A]=0x7F7F; Game.save.gen3RespawnIndex=1
h=OW.healPoint({},true); ok(h.map=='MAP_G04_N00','an unknown map falls back to the list')
Game.save.gen3Vars[0x405A]=0x50B; GV.set('firered')
h=OW.healPoint({},true); ok(h.map=='MAP_G04_N00','plain FireRed keeps its own list')
print(('PASS return point: %d checks'):format(checks))
