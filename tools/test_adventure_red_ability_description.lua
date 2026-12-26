package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data');Data:load()
local Extractor=require('src.import.RomExtractorGen3')
local Json=require('src.link.Json')
local romPath=assert(os.getenv('ADVENTURE_RED_ROM'),'set ADVENTURE_RED_ROM to the patched ROM')
local f=assert(io.open(romPath,'rb'));local rom=f:read('*a');f:close()
f=assert(io.open('tools/rom_manifest_adventure_red.json','rb'))
local manifest=assert(Json.decode(f:read('*a')));f:close()

local source=Data.constants
local constants={abilityOrder=source.abilityOrder,abilities={}}
for id,record in pairs(source.abilities) do
  constants.abilities[id]={id=record.id,index=record.index,name=record.name}
end
local extractor=Extractor.new(rom,'adventure_red',manifest)
extractor._constants=constants
extractor.write=function() end
extractor:extractAbilityDescriptions()

local waterAbsorb=assert(constants.abilities.WATER_ABSORB)
assert(waterAbsorb.description=='Changes water into HP.',
  'patched ROM must supply Water Absorb native ability description; got '
    ..tostring(waterAbsorb.description))
assert(constants.abilityDescriptionSource
    and constants.abilityDescriptionSource:match('^ROM:gAbilityDescriptionPointers '),
  'description table must retain its validated ROM provenance')
print('PASS patched ROM ability description and validated table provenance')
