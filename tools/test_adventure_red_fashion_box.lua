-- Adventure Red's Fashion Box: the outfit list writes the ROM's own variables and Red's walking sheet follows VAR_0x408A.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data');Data:load()
local Phase=require('src.world.AdventureRedStoryPhase')
local Box=require('src.ui.ArFashionBox')
local checks=0
local function eq(got,want,msg) assert(got==want,('FAIL %s\n  got  %s\n  want %s'):format(msg,tostring(got),tostring(want))); checks=checks+1; print('PASS '..msg) end

local item=Data.items.FASHION_BOX
assert(item and item.keyItem,'the Fashion Box is a key item in the import')
eq(#Box.OUTFITS,8,'the ROM list has eight outfits')
eq(Box.OUTFITS[2].name,'FireRed & LeafGreen','named as the ROM names them')
eq(Box.OUTFITS[8].name,'Alola','... to the last')
assert(Box.unlocked({gen3Vars={}},1) and Box.unlocked({gen3Vars={}},2),'the first two are always open')
assert(not Box.unlocked({gen3Vars={}},3),'the Date outfit is locked until VAR_0x4080 holds 0xFF')
assert(Box.unlocked({gen3Vars={[0x4080]=0xFF}},3),'... and open then')
assert(Data.sprites.SPRITE_ADVENTURE_RED_ORIGINAL,'the Original (plain cap) sheet is defined')
eq(Data.sprites.SPRITE_ADVENTURE_RED_ORIGINAL.image,'assets/adventure_red/red_player_original.png','its sheet')
local f=io.open('assets/adventure_red/red_player_original.png','rb'); assert(f,'the sheet is shipped'); f:close()

local game={data=Data,save={gen3Vars={},flags={}}}
local _,walk=Phase.applyPlayerRole(Data,game.save)
eq(walk,'SPRITE_ADVENTURE_RED_ORIGINAL','before the box: the plain red cap (what the ROM shows)')
eq(Box.current(game.save),1,'the box starts on Original')
Box.wear(game,2)
eq(game.save.gen3Vars[0x4054],7,'FireRed/LeafGreen: the ROM writes VAR_0x4054 = 7')
eq(game.save.gen3Vars[0x4059],13,'... and VAR_0x4059 = 13')
eq(game.save.gen3Vars[0x408A],1,'... and the outfit number 1')
eq(Data.field.playerSprites.walk,'SPRITE_ADVENTURE_RED','FireRed & LeafGreen: row 7, the cap with the white band')
eq(Box.current(game.save),2,'the box now stands on FireRed/LeafGreen')
Box.wear(game,1)
eq(game.save.gen3Vars[0x4054],0,'Original: VAR_0x4054 = 0')
eq(game.save.gen3Vars[0x408A],0,'... and outfit 0')
eq(Data.field.playerSprites.walk,'SPRITE_ADVENTURE_RED_ORIGINAL','back to the Original sheet')
-- another character walking keeps their own sheet whatever Red wears
game.save.gen3Vars[0x408A]=1; game.save.gen3Vars[0x4054]=312
local _,w2=Phase.applyPlayerRole(Data,game.save)
eq(w2,'SPRITE_G3_312','Green walks as Green with Red\'s outfit set')

-- the list scrolls and stops like the cartridge's (measured in BizHawk): no wrap, the cursor stays on the
-- third line going down and the second going up while the list moves under it
do
  local pressed
  local fake={data=Data,save={gen3Vars={},flags={}},input={wasPressed=function(_,k) return pressed==k end},
              stack={pop=function() end}}
  local box=Box.new(fake)
  local function press(k,n) for _=1,n or 1 do pressed=k; box:update() end pressed=nil end
  press('up'); eq(box.index,1,'UP on the first row stays (no wrap)')
  press('down',2); eq(box.top,1,'the list holds still while the cursor walks to the third line')
  press('down'); eq(box.index..'/'..box.top,'4/2','row 4: the cursor stays on line 3, the list scrolls')
  press('down',4); eq(box.index..'/'..box.top,'8/5','the last row: the cursor reaches line 4 at the end')
  press('down'); eq(box.index,8,'DOWN on the last row stays (no wrap)')
  press('up',3); eq(box.index..'/'..box.top,'5/4','going up the cursor stays on line 2 while the list moves')
  press('up',4); eq(box.index..'/'..box.top,'1/1','back on the first row')
end
-- the script rows: an open outfit fades, plays the fanfare, wears it, fades back; a locked one speaks then fades out and in
do
  local function names(rows) local o={} for _,r in ipairs(rows) do o[#o+1]=r[1] end return table.concat(o,',') end
  eq(names(Box.rows(2,true)),'g3_lock,g3_fade_screen,g3_play_fanfare,g3_wait_fanfare,g3_fashion_apply,g3_fade_screen,g3_release','an open outfit: fade, fanfare 0x10C, wear, fade in')
  eq(Box.rows(2,true)[3][3],0x10C,'the fanfare is 0x10C (S14707C8)')
  eq(names(Box.rows(3,false)),'g3_lock,show_text,g3_fade_screen,g3_fade_screen,g3_release','a locked outfit: the line, then a fade out and in')
end

-- the six later outfits name SPRITE_G3_<id> walking sheets (VAR_0x4054 = 256, 260, ... 276); once the import has extracted them
-- (RomExtractorGen3: ids 256..276 step 4) the walker uses them
do
  local fakeData={sprites={SPRITE_ADVENTURE_RED_ORIGINAL=true,SPRITE_ADVENTURE_RED=true},field={playerSprites={}}}
  for i=3,8 do
    local id=256+(i-3)*4
    eq(Box.OUTFITS[i].vars[0x4054],id,Box.OUTFITS[i].name..' walks on VAR_0x4054 = '..id)
    fakeData.sprites[('SPRITE_G3_%03d'):format(id)]=true
    local save={gen3Vars={}}
    for v,x in pairs(Box.OUTFITS[i].vars) do save.gen3Vars[v]=x end
    local _,w=Phase.applyPlayerRole(fakeData,save)
    eq(w,('SPRITE_G3_%03d'):format(id),Box.OUTFITS[i].name..' draws its own sheet')
  end
end
print(('ALL %d CHECKS PASSED'):format(checks))
