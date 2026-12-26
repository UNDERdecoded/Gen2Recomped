-- tools/test_adventure_red_volume_art.lua
-- Headless parts of the volume's art composer: the game-font text encoder
-- and the ROM-piece loader (old caches report what is missing).
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
local Art=require('src.ui.AdventureRedVolumeArt')
local checks=0
local function check(ok,msg) assert(ok,'FAIL '..msg); checks=checks+1; print('PASS '..msg) end
local dir=os.getenv('POKEPORT_DATA_DIR')
local root=dir:gsub('/data/generated$','')
local function reader(rel) local f=io.open(root..'/'..rel,'rb'); if not f then return nil end local s=f:read('*a'); f:close(); return s end
local font=dofile(dir..'/font.lua')
local codes=Art.encode(font,'POKéMON…·?')
check(#codes==10,'UTF-8 incl. é … · encodes one code per glyph ('..#codes..')')
check(Art.measure(font,Art.encode(font,'AA'))==2*Art.measure(font,Art.encode(font,'A')),'measure adds glyph widths')
local unk=Art.encode(font,'A\228\184\128A')        -- U+4E00, not in the font
check(#unk==3 and unk[2]==0,'unknown glyph becomes a space, never an error')
local missingAll={Art.loadPieces(function() return nil end)}
check(missingAll[1]==nil and #missingAll[2]>=5,'old cache: loadPieces reports every missing piece')
local pieces,missing=Art.loadPieces(reader, true)
check(pieces~=nil, 'all pieces present after the Task 4 import ('..table.concat(missing or {},',')..')')
-- the inner page per volume: a scene from that part of the story, its line
-- read from the ROM's own text (speaker tag and control codes stripped)
local texts=dofile(dir..'/text.lua')
check(Art.romLine(texts,'TEXT_80A623')=='Tsk! Where did it go!?','vol 1 line from the ROM ('..tostring(Art.romLine(texts,'TEXT_80A623'))..')')
check(Art.romLine(texts,'TEXT_802820')=='Well done indeed… Goodbye forever, my dear Pokédex owners.','vol 0 line, speaker stripped ('..tostring(Art.romLine(texts,'TEXT_802820'))..')')
check(Art.romLine(texts,'TEXT_803540',3)=='It’s alright, little fella. I won’t hurt you.','prologue line: the third box of the Poliwag meeting ('..tostring(Art.romLine(texts,'TEXT_803540',3))..')')
check(Art.romLine(texts,'TEXT_80C328')=='W… Wait a second!! Don’t run away!','vol 2 line')
check(Art.romLine(texts,'TEXT_NOPE')==nil,'missing text -> nil')
check(Art.PAGES['0'].scene=='deoxys' and Art.PAGES.prologue.scene=='poliwag'
  and Art.PAGES['1'].scene=='rain' and Art.PAGES['2'].scene=='bulbasaur','one scene per volume; rain stays on vol 1')
-- an import without a page's extra sprite still builds the book (that
-- volume falls back to the rain page)
local noExtras={Art.loadPieces(function(rel) if rel:find('deoxys',1,true) then return nil end return reader(rel) end, true)}
check(noExtras[1]~=nil,'a missing page sprite does not block the volume')
print(('ALL %d CHECKS PASSED'):format(checks))
