-- R2 regression (2026-10-11): Pallet Town / garden half-cut tree edges.
-- Cause: connected maps outside the Chapter 1 slice (MAP_G03_N67 south of
-- Pallet, MAP_G03_N19 north of the garden, until Chapter 2 imported it) were not imported, so their edge
-- rows fell back to the 2x2 border patch, whose tree phase does not meet the
-- maps' own treelines. They are now imported as render-only strips.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data');Data:load()
local OW=require('src.world.OverworldController')
local TileRenderer=require('src.render.TileRenderer')
local DayNight=require('src.world.AdventureRedDayNight')
DayNight.currentHour=function() return 22 end -- night stage for this check

local ROM=assert(os.getenv('ADVENTURE_RED_ROM'),'set ADVENTURE_RED_ROM to the patched ROM')
local f=assert(io.open(ROM,'rb'));local rom=f:read('*a');f:close()
local function u32(o) local a,b,c,d=rom:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
local GROUPS=3483304 -- gMapGroups, tools/rom_manifest_adventure_red.json
local function layoutBlocks(group,num)
  local header=u32(u32(GROUPS+group*4)-0x08000000+num*4)-0x08000000
  local layout=u32(header)-0x08000000
  local w,h,blk=u32(layout),u32(layout+4),u32(layout+12)-0x08000000
  return w,h,rom:sub(blk+1,blk+w*h*2)
end

local function find(list,id) for _,n in ipairs(list) do if n.id==id then return n end end end
local checks=0
local function check(ok,msg) assert(ok,'FAIL '..msg);checks=checks+1;print('PASS '..msg) end

for _,s in ipairs({{'MAP_G03_N67',3,67,'MAP_G03_N00'},{'MAP_G03_N20',3,20,'MAP_G03_N01'}}) do
  local def=Data.maps[s[1]]
  -- the whole cartridge is imported now, so what used to be a render-only strip is the real map
  check(def and def.renderOnly~=true,s[1]..' is a real map beside '..s[4])
  local w,h,blocks=layoutBlocks(s[2],s[3])
  check(def.width==w and def.height==h and def.blocks==blocks,s[1]..' blocks equal the patched ROM layout')
  check(TileRenderer.adventureRedLighting(Data,s[4])=='night'
    and TileRenderer.adventureRedLighting(Data,s[1])=='night',
    s[1]..' lights as the map it is drawn into (night at 22:00)')
end

local pallet=OW.computeNeighbors(Data.maps,'MAP_G03_N00',1,240,160)
local south=find(pallet,'MAP_G03_N67')
check(south and south.ox==4*16 and south.oy==30*16,'N67 sits below Pallet at the ROM offset 4')
local gardenAt=find(pallet,'MAP_G04_N05')
check(gardenAt,'garden is a neighbour of Pallet')
-- Route 1 is a real map since Chapter 2, so it is a legitimate two-hop neighbour
-- (a strip is not); it sits directly above the garden, clear of Pallet's body.
local routeAt=find(pallet,'MAP_G03_N19')
check(routeAt and routeAt.ox==gardenAt.ox and routeAt.oy+40*16==gardenAt.oy,
  'Route 1 sits above the garden, two hops from Pallet')
local garden=OW.computeNeighbors(Data.maps,'MAP_G04_N05',1,240,160)
-- Chapter 2 imported Route 1 for real (it is no longer a strip): it is the
-- garden's northern neighbour with its own objects and no renderOnly flag.
local north=find(garden,'MAP_G03_N19')
check(north and north.ox==0 and north.oy==-40*16,'N19 sits above the garden at the ROM offset 0')
check(Data.maps.MAP_G03_N19.renderOnly~=true and #Data.maps.MAP_G03_N19.objects>0,
  'MAP_G03_N19 (Route 1) is a real map now, with its objects')

print(('ALL %d CHECKS PASSED'):format(checks))
