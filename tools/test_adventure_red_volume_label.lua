-- tools/test_adventure_red_volume_label.lua
-- The launcher volume's label follows the save's story phase (read-only),
-- and its subtitle is the ROM's own chapter-card text.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
local Art=require('src.ui.AdventureRedVolumeArt')
local checks=0
local function check(ok,msg) assert(ok,'FAIL '..msg); checks=checks+1; print('PASS '..msg) end
check(Art.labelForSave(nil)=='0','no save -> Volume 1, opening')
check(Art.labelForSave({})=='0','fresh save -> Volume 1, opening')
check(Art.labelForSave({adventureRed={storyPhase='prologue_ten_years_ago'}})=='prologue','prologue phase')
check(Art.labelForSave({gen3Vars={[0x4054]=0x17F}})=='prologue','legacy prologue var (as Phase.resolve)')
check(Art.labelForSave({flags={FLAG_G3_0021=true}})=='1','chapter 1 flag')
check(Art.labelForSave({flags={FLAG_G3_002A=true},adventureRed={storyPhase='chapter1_phantom_pokemon'}})=='2','chapter 2 flag outranks stored phase')
local s={adventureRed={storyPhase='prologue_ten_years_ago'},flags={FLAG_G3_0021=true}}
check(Art.labelForSave(s)=='1' and s.adventureRed.storyPhase=='prologue_ten_years_ago','read-only: save not mutated')
-- subtitles come from the ROM's chapter cards
local texts=dofile(os.getenv('POKEPORT_DATA_DIR')..'/text.lua')
check(Art.subtitle('prologue',texts)=='Ten years ago…','prologue subtitle from TEXT_8028F4')
check(Art.subtitle('1',texts)=='Phantom Pokémon','chapter 1 subtitle from TEXT_80341D')
check(Art.subtitle('2',texts)=='Missing Pokemon','chapter 2 subtitle from TEXT_80AB43 (ROM spelling)')
check(Art.subtitle('0',texts)=='','the opening has no subtitle')
check(Art.subtitle('1',nil)=='','missing text table -> empty subtitle')
-- the tag is VOLUME n, CHAPTER m: one saga a volume
local V=Art.VOLUMES
check(V['3'].line=='VOLUME 1' and V['3'].chapter=='CHAPTER 3' and V['3'].badge=='1','chapter 3 is Volume 1, Chapter 3')
check(V['29'].chapter=='CHAPTER 29' and V['2-1'].line=='VOLUME 2' and V['2-1'].chapter=='CHAPTER 1','29 chapters, then Volume 2 begins')
for n=1,29 do local t=Art.subtitle(tostring(n),texts); check(t~='' and #t<30,('chapter %d has its title from the ROM (%s)'):format(n,t)) end
-- the launcher reads one slot's save without loading it as the game's
local SaveData=require('src.core.SaveData')
check(type(SaveData.readSlot)=='function','SaveData.readSlot exists')
check(SaveData.readSlot('adventure_red',nil)==nil,'readSlot with no slot id -> nil')
check(SaveData.readSlot('no_such_game','slot1')==nil,'readSlot for an unknown version -> nil')
print(('ALL %d CHECKS PASSED'):format(checks))
