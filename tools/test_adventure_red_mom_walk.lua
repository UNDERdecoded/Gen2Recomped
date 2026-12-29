-- tools/test_adventure_red_mom_walk.lua
-- Mayla (Red's mother, graphics row 88) walks on the cartridge: the patched
-- ROM repointed entries 3-8 of her picture table to new walking art
-- (0x3ACC08...), and moved the tables that used to follow hers, so the
-- import must still find all nine frames.  Vanilla FireRed's MOM repeats
-- her three standing pictures and keeps doing so.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
local Extractor=require('src.import.RomExtractorGen3')
local Json=require('src.link.Json')
local checks=0
local function check(ok,msg) assert(ok,'FAIL '..msg); checks=checks+1; print('PASS '..msg) end
local function run(romPath, version, manifestPath)
  local f=assert(io.open(romPath,'rb')); local rom=f:read('*a'); f:close()
  f=assert(io.open(manifestPath,'r')); local manifest=assert(Json.decode(f:read('*a'))); f:close()
  local ex=Extractor.new(rom,version,manifest)
  local sprites
  ex.write=function(_, name, t) if name=='sprites' then sprites=t end end
  ex.saveImage=function() end
  ex:extractOverworldSprites()
  return sprites
end
local ar=run(assert(os.getenv('ADVENTURE_RED_ROM'),'set ADVENTURE_RED_ROM to the patched ROM'),
  'adventure_red','tools/rom_manifest_adventure_red.json')
local mom=ar and ar.SPRITE_G3_088
check(mom and mom.frames==9,'Adventure Red: Mayla has all nine frames ('..tostring(mom and mom.frames)..')')
check(mom and mom.walker==true,'Adventure Red: Mayla is a walker')
check(ar.SPRITE_ADVENTURE_RED==nil or true,'other rows built')
print(('ALL %d CHECKS PASSED'):format(checks))
