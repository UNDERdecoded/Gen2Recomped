package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data');Data:load()
require('src.render.Font').load(Data)
local S=require('src.core.Sound')
for _,key in ipairs({'play','playCry','playMove','playMoveCry','stopLoop'}) do S[key]=function() end end
local M=require('src.core.Music');M.playBattle=function() end;M.play=function() end
local save=require('src.core.SaveData').newGame()
save.party={require('src.pokemon.Pokemon').new(Data,'POLIWHIRL',17)}
local stack={states={}}
function stack:push(state) self.states[#self.states+1]=state end
function stack:pop() return table.remove(self.states) end
function stack:top() return self.states[#self.states] end
local game={data=Data,save=save,stack=stack,
 input={wasPressed=function() return true end,isDown=function() return true end}}
local B=require('src.battle.BattleState')
local b=B.newTrainer(game,Data.constants.trainerOrder[0],1)
b.endBattleText=Data.text.TEXT_80A2F6;b.endBattleTextNative=true
stack:push(b);b:enter()
for _=1,1000 do b:update(1/60);if b.phase=='menu' then break end end
for _,mon in ipairs(b.enemyParty) do mon.hp=0 end
b.queue={};b.current=nil;b.nextInsert=0;b.phase='messages';b:onFaint(b.enemy)
local positions={}
local seen=false
for _=1,2000 do
 b:update(1/60)
 local off=b.picOff and b.picOff.foe
 if b.showEnemyTrainer and off then positions[#positions+1]=off.x end
 if b.current and b.current.text and b.current.text:find('I need backup!',1,true) then
  seen=true
  assert(off and off.x==32,'native victory trainer must settle at center208, not192; offset='..tostring(off and off.x))
  break
 end
end
assert(seen,'victory speech did not play')
assert(positions[1]==128,'native victory trainer starts at center304, fully outside the field')
for i=2,49 do assert(positions[i]==128-(i-1)*2,'native victory slide must take48 two-pixel steps') end
print('PASS native victory trainer304-to208 over48 frames before defeat speech')
