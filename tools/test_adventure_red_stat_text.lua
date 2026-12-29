-- Stat changes in battle: the hack prints the Game Boy Advance's lines (ROM 0x3FCB44, 0x3FB7D7, 0x3FCBB9), other games keep theirs.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
local GV=require('src.core.GameVersion'); GV.set('adventure_red')
local ME=require('src.battle.MoveEffects'); local G3=require('src.battle.Gen3MoveEffects')
local checks=0
local function is(got,want,m) assert(got==want,'FAIL '..m..': '..tostring(got)); checks=checks+1; print('PASS '..m) end
local function mon() return {isPlayer=true,name='Mewtwo',mon={nickname='Mewtwo',species='MEWTWO',hp=100,stats={hp=100}},stages={}} end
local battle={rng=function() return 0 end}
local function line(m,stat,d) return ME.changeStage(battle,m,stat,d,false)[1] end
local m=mon()
is(line(m,'spdef',2),"Mewtwo's Sp. Def\nsharply rose!",'Amnesia')
line(m,'spdef',2); line(m,'spdef',2)
is(line(m,'spdef',2),"Mewtwo's Sp. Def\nwon't go higher!",'a fourth Amnesia')
is(#ME.quietStage(battle,m,'spdef',1,false),0,'a side effect says nothing at the top')
is(line(m,'attack',-1),"Mewtwo's Attack\nfell!",'one stage down')
is(line(m,'evasion',-2),"Mewtwo's evasiveness\nharshly fell!",'two stages down')
local b=mon(); b.stages={attack=6,defense=6}
is(G3.primary.BULK_UP_EFFECT(battle,b,b)[1],"Mewtwo's stats won't\ngo any higher!",'Bulk Up at the top')
GV.set('firered'); m=mon(); line(m,'spdef',2); line(m,'spdef',2); line(m,'spdef',2)
is(line(m,'spdef',2),'Nothing happened!','plain FireRed keeps its line')
is(line(m,'attack',2),"Mewtwo's\nATTACK\ngreatly rose!",'plain FireRed keeps its names')
print(('PASS stat text: %d checks'):format(checks))
