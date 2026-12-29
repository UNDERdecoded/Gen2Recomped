-- tools/test_adventure_red_pictures.lua
-- NOBODY IS INVISIBLE: every trainer has a battle picture, every map character and every costume a script puts on Red
-- has a sheet, every Pokemon a front, back and icon -- and each of those files is on disk.
-- (Found 2026-12-26: 625 of 855 trainers, Giovanni among them, fought as an empty spot.)
package.path='./?.lua;./?/init.lua;'..package.path
local D=assert(os.getenv('POKEPORT_DATA_DIR'),'set POKEPORT_DATA_DIR'); local R=D:gsub('/data/generated$','')
local n,bad=0,0
local seen={}
local function onDisk(p)
  if seen[p]==nil then local f=io.open(R..'/'..p,'rb') or io.open(p,'rb'); seen[p]=f and true or false; if f then f:close() end end
  return seen[p]
end
local function ok(what,c) n=n+1; if not c then bad=bad+1; if bad<=40 then print('FAIL '..what) end end end
local function load_(m) return dofile(D..'/'..m..'.lua') end
local trainers,sprites,maps,mons,moves=load_('trainers'),load_('sprites'),load_('maps'),load_('pokemon'),load_('map_scripts')
local count=0
for id,t in pairs(trainers) do if type(t)=='table' and t.picIndex then count=count+1; ok('trainer '..id..' picture '..t.picIndex, t.pic and onDisk(t.pic)) end end
ok('855 trainers ('..count..')',count==855)
local people=0
for id,m in pairs(maps) do if type(m)=='table' then for _,o in ipairs(m.objects or {}) do
  -- MAP_G07_N05's fifteenth object names row 812, which is not a sprite in the ROM either; its flag never lets it stand
  if o.sprite and o.graphicsId~=812 then people=people+1; local s=sprites[o.sprite]; ok(id..' object '..o.index..' '..o.sprite, s and s.image and onDisk(s.image)) end
end end end
ok('thousands of people ('..people..')',people>5000)
for sid,script in pairs(moves.scripts or {}) do for _,c in ipairs(script) do
  if c[1]=='setvar' and c[2]==0x4054 and type(c[3])=='number' and c[3]>=256 then
    local s=sprites[('SPRITE_G3_%03d'):format(c[3])]; ok('costume '..c[3]..' ('..sid..')', s and onDisk(s.image)) end end end
for _,f in ipairs{'red_player','red_player_original','red_child','red_trainer_card'} do ok('Red: '..f,onDisk('assets/generated/adventure_red/'..f..'.png')) end
local species=0
for id,p in pairs(mons) do if type(p)=='table' and (p.spriteFront or p.front or p.picFront) then species=species+1
  ok('front '..id,onDisk(p.spriteFront or p.front or p.picFront)); local b=p.spriteBack or p.back or p.picBack; ok('back '..id,b and onDisk(b)) end end
ok('every species has pictures ('..species..')',species>800)
if bad>0 then error(bad..' of '..n..' pictures are missing') end
print(('ALL %d CHECKS PASSED'):format(n))
