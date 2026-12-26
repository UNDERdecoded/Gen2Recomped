package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data');Data:load()
require('src.render.Font').load(Data)
local S=require('src.core.Sound')
for _,key in ipairs({'play','playCry','playId','playMove','playMoveCry','stopLoop'}) do S[key]=function() end end
local M=require('src.core.Music');M.playBattle=function() end;M.play=function() end
local save=require('src.core.SaveData').newGame()
save.party={require('src.pokemon.Pokemon').new(Data,'POLIWHIRL',17)}
save.party[1].moves={{id='WATER_GUN',pp=25,maxPp=25}}
local stack={states={}}
function stack:push(state) self.states[#self.states+1]=state end
function stack:pop() return table.remove(self.states) end
function stack:top() return self.states[#self.states] end
local game={data=Data,save=save,stack=stack,
 input={wasPressed=function() return true end,isDown=function() return true end},
 overworld={battleWeather=function() return 'RAIN' end}}
local B=require('src.battle.BattleState')
local b=B.newTrainer(game,Data.constants.trainerOrder[0],1)
-- FireRed's overworld-weather script speaks once before the first menu
-- (native captures, 2026-10-11): "It is raining." with the rain effect.
local opening=0
local sayFirst=b.sayNext
b.sayNext=function(self,text,...)
 if text=='It is raining.' then opening=opening+1 end
 return sayFirst(self,text,...)
end
stack:push(b);b:enter()
for _=1,1000 do b:update(1/60);if b.phase=='menu' then break end end
assert(b.phase=='menu')
assert(opening==1,'map rain must announce itself once before the first menu')
local Rain=require('src.battle.AdventureRedRain')
local starts,lines=0,0
local begin=Rain.beginBattle
Rain.beginBattle=function(battle) starts=starts+1;return begin(battle) end
local sayNext=b.sayNext
b.sayNext=function(self,text,...)
 if text=='Rain continues to fall.' then lines=lines+1 end
 return sayNext(self,text,...)
end
b.enemy.mon.hp=1
b:resolveTurn(save.party[1].moves[1])
local sawRain=false
for _=1,2000 do
 b:update(1/60)
 -- the opening announcement's drop tail may still be falling (the native
 -- tail overlaps); only a running rain SCRIPT may not overlap the faint
 if b.nativeRain and b.nativeRain:isScriptActive() then
  sawRain=true
  assert(b.enemy.species=='SANDSHREW' and b.enemy.mon.hp>0,
   'rain must start after XP and replacement, not over the fainted Zubat')
 end
 if b.phase=='menu' then break end
end
assert(b.enemy.species=='SANDSHREW','native next Pokémon was not sent out')
assert(sawRain,'native weather upkeep must run after first faint and next sendout')
assert(b.phase=='menu','weather script must release battle control after next sendout')
assert(starts==1 and lines==1,'replacement turn must emit exactly one rain line and effect')
-- A nonlethal turn still performs ordinary weather upkeep once.
b:resolveTurn({id='SPLASH',pp=20,maxPp=20})
for _=1,2000 do b:update(1/60);if b.phase=='menu' then break end end
assert(b.phase=='menu' and starts==2 and lines==2,'surviving enemy must retain ordinary rain upkeep')
-- The last KO reaches victory; no additional rain script may be queued.
b.nativeRain=nil
b.enemy.mon.hp=1
b:resolveTurn(save.party[1].moves[1])
for _=1,2000 do
 b:update(1/60)
 assert(not (b.nativeRain and b.nativeRain:isScriptActive()),'final KO must proceed to victory without another rain script')
 if b.result then break end
end
assert(b.result=='win','final KO must settle the battle')
assert(starts==2 and lines==2,'final KO must not emit another rain line or effect')
Rain.beginBattle=begin
print('PASS real first faint, next sendout, native rain and control return')
