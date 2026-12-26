-- tools/test_adventure_red_party_natives.lua -- Adventure Red's party routines: find a slot, remove a slot, evolve by story.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub'); require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data'); Data:load()
local C=require('src.script.Commands'); local G=require('src.script.Gen3Commands'); local P=require('src.pokemon.Pokemon')
local egg=P.new(Data,'POLIWHIRL',5); egg.isEgg=true
local save={party={egg,P.new(Data,'PIKA',20),P.new(Data,'POLIWHIRL',25)},flags={},gen3Vars={},pokedex={seen={},owned={}}}
local ctx={save=save,game={data=Data,save=save}}   -- the shape the game passes: data lives on ctx.game
local function slot(sp,skip) G.setVar(save,0x8004,sp); C.g3_adventure_party_slot(ctx,skip); return G.getVar(save,0x800D) end
assert(slot(61,true)==2,'FAIL the egg must be skipped'); assert(slot(61,false)==0,'FAIL the egg counts here')
assert(slot(1082,true)==1 and slot(150,true)==255,'FAIL slot of Pika / none')
local into; require('src.pokemon.Evolution').evolve=function(_,mon,sp,done) into=sp; mon.species=sp; done() end
slot(61,true); G.setVar(save,0x8005,62); C.g3_adventure_evolve(ctx)
assert(into=='POLIWRATH' and save.party[3].species=='POLIWRATH','FAIL Poliwhirl into Poliwrath')
into=nil; slot(150,true); C.g3_adventure_evolve(ctx); assert(into==nil,'FAIL nobody to evolve')
G.setVar(save,0x8004,0); C.g3_adventure_remove_slot(ctx); assert(#save.party==2 and save.party[1].species=='PIKA','FAIL remove slot 0')
G.setVar(save,0x8004,2); C.g3_adventure_remove_slot(ctx); assert(#save.party==2,'FAIL a slot past the end is left alone')
G.setVar(save,0x8004,1); C.g3_adventure_remove_slot(ctx); G.setVar(save,0x8004,0); C.g3_adventure_remove_slot(ctx); assert(#save.party==1,'FAIL the last one stays')
print('PASS party routines')
