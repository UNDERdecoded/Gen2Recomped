-- ROM RandomWildSpeciesForms.Unown / UnlockedUnownLetterSets:
-- one-based stored forms A..Z, !, ?; the puzzle-unlocked groups and the
-- wUnlockedUnowns byte are the import's (round 117: Gen2RomTables ->
-- field.gen2RomTables.unown, read off the ROM).
local U={}
local function tbl()
 local G=package.loaded["src.core.Game"]
 return require("src.import.Gen2RomTables").get(G,"unown")
end
function U.choose(save,rng)
 local t=tbl()
 -- no import table (a test, an old cache): the first letter
 if not(t and t.sets and t.address)then return 1 end
 local mask=save and save.g2Wram and save.g2Wram[t.address] or 0
 -- Older port saves never recorded this byte when completing puzzles.
 if mask==0 then mask=1 end
 local eligible={}
 for i,group in ipairs(t.sets)do
  if math.floor(mask/2^(i-1))%2==1 then
   for _,form in ipairs(group)do eligible[#eligible+1]=form end
  end
 end
 return eligible[(rng or love.math.random)(1,#eligible)]
end
function U.unlock(save,picture)
 local t=tbl()
 local i=tonumber(picture)
 if not(t and t.sets and t.address)or not i or i<0 or i>=#t.sets then return end
 save.g2Wram=save.g2Wram or {}
 local mask=save.g2Wram[t.address] or 0
 local bit=2^i
 if math.floor(mask/bit)%2==0 then mask=mask+bit end
 save.g2Wram[t.address]=mask
end
return U
