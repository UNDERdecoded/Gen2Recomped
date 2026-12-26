-- Adventure Red: (1) a blackout goes where the script that last ran `setrespawn` stands (1 = Red's house, 2 = Pallet's
-- Pokemon Center, 3 = Viridian's), not through FireRed's table (which sent a loss after healing in Pallet to Viridian);
-- (2) the Viridian Gym scene's party edit (specials 6 and 23) puts SOLAR BEAM into the new Bulbasaur's fourth move slot;
-- (3) the battle HUD has gender symbols (the importer reads them from the manifest's `healthboxGender`).
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data');Data:load()
local checks=0
local function eq(got,want,msg) assert(got==want,('FAIL %s\n  got  %s\n  want %s'):format(msg,tostring(got),tostring(want))); checks=checks+1; print('PASS '..msg) end

local list=Data.constants.gen3HealLocations
eq(#list,3,'three respawn points')
eq(Data.constants.gen3DefaultRespawnIndex,1,'new games respawn at index 1')
eq(list[1].respawn.map,'MAP_G04_N00','1: Red\'s house')
eq(list[2].respawn.map,'MAP_G04_N09','2: Pallet\'s Pokemon Center')
eq(list[2].map,'MAP_G03_N00','2: outdoors in Pallet')
eq(list[3].respawn.map,'MAP_G05_N11','3: Viridian\'s Pokemon Center')
for i,row in ipairs(list) do
  eq(type(Data.maps[row.respawn.map]),'table','respawn '..i..' map exists in the import')
end

-- the party edit
local G3=require('src.script.Gen3Commands')
Data.maps=Data.maps
local special=G3.SPECIALS[0x1000+23]
assert(special,'special 23 (the party edit) is served')
local bulb={species='BULBASAUR',level=11,moves={{id='TACKLE',pp=35},{id='GROWL',pp=40},{id='LEECH_SEED',pp=10},{id='VINE_WHIP',pp=10}}}
local save={party={{species='POLIWHIRL',level=5,moves={{id='POUND',pp=35}}},bulb},gen3Vars={[0x8004]=1,[0x8005]=3,[0x8006]=76}}
special({game={data=Data},save=save})
eq(#bulb.moves,4,'still four moves')
eq(bulb.moves[4].id,'SOLARBEAM','SOLAR BEAM in the fourth slot')
eq(bulb.moves[1].id,'TACKLE','the other moves stay')
eq(save.party[1].moves[1].id,'POUND','the other party member is untouched')
eq(bulb.moves[4].pp,Data.moves.SOLARBEAM.pp,'PP from the move table')

-- the gender symbols
local h=Data.constants.gen3BattleHud
assert(h and h.gender,'the battle HUD record names the gender symbols (re-import after the manifest change)')
eq(h.gender.male.text,'\xE2\x99\x82','male symbol')
eq(h.gender.female.text,'\xE2\x99\x80','female symbol')
print(('ALL %d CHECKS PASSED'):format(checks))
