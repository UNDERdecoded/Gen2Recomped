-- Adventure Red: VAR_0x4054 is the avatar's graphics id.  383 (0x17F) is the child of the opening, 0 is Red, and a
-- scene starring someone else sets that character's id (312 = Green in Viridian Forest at the end of Chapter 2).
-- The player's walking sheet follows it (AdventureRedStoryPhase.applyPlayerRole).
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data');Data:load()
local Phase=require('src.world.AdventureRedStoryPhase')
local checks=0
local function eq(got,want,msg) assert(got==want,('FAIL %s\n  got  %s\n  want %s'):format(msg,tostring(got),tostring(want))); checks=checks+1; print('PASS '..msg) end

local function walkFor(vars, flags)
  local save={gen3Vars=vars or {}, flags=flags or {}}
  Phase.applyPlayerRole(Data,save)
  return Data.field.playerSprites.walk
end

eq(walkFor({}),'SPRITE_ADVENTURE_RED_ORIGINAL','no variable: Red (the plain-cap sheet, native row 0)')
eq(walkFor({[0x4054]=0}),'SPRITE_ADVENTURE_RED_ORIGINAL','variable 0: Red')
eq(walkFor({[0x4054]=7}),'SPRITE_ADVENTURE_RED_ORIGINAL','row 7 is Red in the other outfit')
eq(walkFor({[0x4054]=83}),'SPRITE_G3_083','83 is Erika (the Gym scene that ends Chapter 15)')
eq(walkFor({[0x4054]=6}),'SPRITE_G3_006','6 is a Muk, not one of Red\'s poses')
for _,id in ipairs({440,441,448,457,462,477,504,551,663}) do eq(walkFor({[0x4054]=id}),('SPRITE_G3_%d'):format(id),'later lead '..id) end
local ok=Data.sprites and Data.sprites.SPRITE_G3_312
assert(ok,'SPRITE_G3_312 (Green) is in the import')
eq(walkFor({[0x4054]=312}),'SPRITE_G3_312','312 is Green')
eq(walkFor({[0x4054]=0}),'SPRITE_ADVENTURE_RED_ORIGINAL','back to Red when the scene clears it')
eq(walkFor({[0x4054]=0x17F}),'SPRITE_ADVENTURE_RED_CHILD','383 stays the child of the opening (story phase), not a G3 sheet')
eq(walkFor({[0x4054]=9999}),'SPRITE_ADVENTURE_RED_ORIGINAL','an id with no extracted sheet leaves Red')
print(('ALL %d CHECKS PASSED'):format(checks))
