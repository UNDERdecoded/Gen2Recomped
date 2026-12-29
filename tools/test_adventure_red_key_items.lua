-- Adventure Red's Lens (EV-IV screen), Evol Coral (an item that runs a script) and the ROM's own scrolling lists.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
local GV=require('src.core.GameVersion'); GV.set('adventure_red')
local Data=require('src.core.Data');Data:load()
local Lens,Items=require('src.ui.ArLens'),require('src.ui.ArKeyItems')
local checks=0
local function eq(got,want,msg) assert(got==want,('FAIL %s\n  got  %s\n  want %s'):format(msg,tostring(got),tostring(want))); checks=checks+1; print('PASS '..msg) end
local art=Data.constants.gen3FRLGArt
eq(#art.arLists[0]>=19,true,'list 0 has the nineteen forms')
eq(art.arLists[0][9],'Sylveon','... in the ROM order'); eq(art.arLists[2][1],'Pallet Town','list 2 is the towns')
eq(type(art.arLens.page),'string','the Lens page is imported')
for id,label in pairs(Items.SCRIPTS) do eq(Data.map_scripts.scripts[label]~=nil,true,id..' has its script in the import') end
local mon={evs={hp=4,attack=252,defense=0,speed=252,spatk=0,spdef=0},ivs={hp=31,attack=5,defense=31,speed=31,spatk=0,spdef=9}}
local l=Lens.lines(mon)
eq(l[1],'hp:004atk:252def:000','effort values in threes, as the ROM writes them'); eq(l[2],'spd:252sat:000sde:000','... speed, special attack, special defence')
eq(l[3],'hp:31 atk:05 def:31','individual values in twos'); eq(l[4],'spd:31 sat:00 sde:09','... and the rest')
local popped,back=0,0
local stack={pop=function() popped=popped+1 end,push=function(self,s) self.top=s end}
local keys={}
local game={data=Data,save={party={mon,mon,mon,mon}},stack=stack,input={wasPressed=function(_,k) return keys[k] end}}
local s=Lens.new(game,{reopen=function() back=back+1 end})
eq(s:move(-1,0),false,'no step off the left edge'); eq(s:move(0,1),true,'down to the fourth'); eq(s.index,4,'... the fourth')
eq(s:move(1,0),false,'no step onto an empty place'); eq(s:move(0,1),false,'no third row')
keys.b=true; for _=1,60 do if popped==0 then s:update(1/60) end end
eq(popped,1,'B leaves once'); eq(back,1,'... and the Start menu comes back')
eq(Items.use(game,'POTION'),false,'any other item goes its usual way')
local closed=0; eq(Items.use(game,'LENS',function() closed=closed+1 end),true,'the bag hands the Lens over'); eq(closed,1,'... and closes'); eq(getmetatable(stack.top),Lens,'... the screen is up')
GV.set('firered'); eq(Items.handles('LENS'),false,'plain FireRed has none of this')
print(('PASS %d checks'):format(checks))
