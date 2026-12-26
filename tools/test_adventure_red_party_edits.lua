-- Adventure Red's party edits: specials 15 (EVs, contest), 19 (friendship), 20 (ball), 24 (species), 98 (remove) and the party swap.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub'); require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data'); Data:load()
local C=require('src.script.Commands'); local G=require('src.script.Gen3Commands'); local P=require('src.pokemon.Pokemon')
local save={party={P.new(Data,'PIKA',20),P.new(Data,'POLIWHIRL',25)},flags={},gen3Vars={},pokedex={seen={},owned={}}}
local ctx={save=save,game={data=Data,save=save}}
local function run(id,a,b,c) G.setVar(save,0x8004,a); G.setVar(save,0x8005,b or 0); G.setVar(save,0x8006,c or 0); return G.AR_SPECIALS[4096+id](ctx) end
local m=save.party[2]; m.happiness=nil; run(19,1,10); assert(m.happiness==(Data.pokemon.POLIWHIRL.friendship or 70)+10,'starts at the species value')
m.happiness=250
run(19,1,10); assert(m.friendship==255 and m.happiness==255,'friendship is capped'); run(19,1,256+5); assert(m.friendship==250,'and can fall')
run(15,1,7,30); assert(m.contest.beauty==30,'beauty'); run(15,1,0,4); assert(m.evs.hp>=4,'hp effort')
run(20,1,6); assert(m.ball==Data.constants.itemOrder[6],'ball')
assert(run(24,1)==61 and run(24,5)==0,'species number')
C.g3_adventure_swap_party(ctx); assert(#save.party==0 and #save.arKeptParty==2,'party kept'); save.party[1]=P.new(Data,'PIKA',5)
C.g3_adventure_swap_party(ctx); assert(#save.party==2 and save.party[2]==m and #save.arKeptParty==1,'party back')
run(98,0); assert(#save.party==1 and save.party[1]==m,'slot 0 removed'); run(98,15); assert(#save.party==0,'all removed')
print('PASS adventure red party edits')
