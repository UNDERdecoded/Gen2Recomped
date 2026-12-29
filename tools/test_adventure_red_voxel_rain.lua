-- Adventure Red: rain in the voxel world (2026-10-15).
-- The flat path draws FireRed's raindrops in its OBJ pass and darkens the field
-- palettes (gamma level 3 = 13/16); the voxel pipeline owns the whole frame, so
-- the drops are repeated over the free-camera view (AdventureRedFieldRain.drawOver)
-- and the scene tint carries the same factor (DRAMATIC_SHAPE DayNight.tint).
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local checks=0
local function check(ok,msg) assert(ok,'FAIL '..msg);checks=checks+1;print('PASS '..msg) end

-- 1. drawOver: the 240x160 field centred in the view and repeated to every edge
local FieldRain=require('src.world.AdventureRedFieldRain')
local origins,tx,ty={},0,0
local stackX,stackY={},{}
love.graphics.push=function() stackX[#stackX+1]=tx;stackY[#stackY+1]=ty end
love.graphics.pop=function() tx=table.remove(stackX);ty=table.remove(stackY) end
love.graphics.translate=function(x,y) tx=tx+x;ty=ty+y end
local rain=setmetatable({},{__index=FieldRain})
rain.draw=function() origins[#origins+1]={tx,ty} end
local function cover(w,h)
  origins={}
  rain:drawOver({},0,0,w,h)
  local x0,y0,x1,y1=1e9,1e9,-1e9,-1e9
  for _,o in ipairs(origins) do
    x0,y0=math.min(x0,o[1]),math.min(y0,o[2]);x1,y1=math.max(x1,o[1]+240),math.max(y1,o[2]+160)
  end
  return x0,y0,x1,y1
end
local x0,y0,x1,y1=cover(240,160)
check(x0<=0 and y0<=0 and x1>=240 and y1>=160,'the GBA field alone is covered')
local found=false
for _,o in ipairs(origins) do if o[1]==0 and o[2]==0 then found=true end end
check(found,'the field itself stays at the origin when the view is exactly 240x160')
x0,y0,x1,y1=cover(960,540)
check(x0<=0 and y0<=0 and x1>=960 and y1>=540,'a 960x540 view is covered to every edge')
check(#origins>1 and #origins<=25,'the field repeats, and stays bounded ('..#origins..' copies)')
local centred=false
for _,o in ipairs(origins) do if o[1]==360 and o[2]==190 then centred=true end end
check(centred,'a copy sits centred in the view')
check(tx==0 and ty==0,'every push is popped')

-- 2. the scene tint: rain multiplies the outdoor tint by 13/16, indoors and dry weather leave it alone
local mods={ModSetting={new=function() return {get=function() return 'day' end} end}}
local V={require=function(n) return mods[n] or {} end}
local DN=assert(loadfile('mods/DRAMATIC_SHAPE/lib/DayNight.lua'))(V)
local Game=package.loaded['src.core.Game'] or require('src.core.Game')
Game.save=Game.save or {}
Game.save.gen3WeatherActive=0
local dry=DN.tint(true)
local dr,dg,db=dry[1],dry[2],dry[3]
Game.save.gen3WeatherActive=3
local wet=DN.tint(true)
check(DN.raining()==true,'weather 3 is rain')
check(math.abs(wet[1]-dr*13/16)<1e-9 and math.abs(wet[2]-dg*13/16)<1e-9 and math.abs(wet[3]-db*13/16)<1e-9,'outdoor tint is darkened by 13/16')
check(dry[1]==dr and dry[2]==dg and dry[3]==db,'the dry tint table is not written to')
local indoor=DN.tint(false)
check(indoor[1]==1 and indoor[2]==1 and indoor[3]==1,'indoors stays neutral in the rain')
Game.save.gen3WeatherActive=11
check(DN.raining()==false,'weather 11 is not rain')
Game.save.gen3WeatherActive=3
require('src.core.GameVersion').set('firered')
check(DN.raining()==false,'only Adventure Red takes the rain gamma')
require('src.core.GameVersion').set('adventure_red')

print('ALL '..checks..' CHECKS PASSED')
