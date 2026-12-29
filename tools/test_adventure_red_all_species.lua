-- tools/test_adventure_red_all_species.lua -- the whole species table is imported: every species builds a battler, and every wild slot and
-- trainer row of the game names one (0 and 65535 are the tables' own empty marks).
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub'); require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data'); Data:load()
local P=require('src.pokemon.Pokemon'); local n,bad,nomove,badmove,badab,badevo=0,0,0,0,0,0; local order=Data.constants.speciesOrder; local ids={}
for i,id in ipairs(order) do local d=Data.pokemon[id]; if d and not d.unused then
  local ok,m=pcall(P.new,Data,id,50); if not ok then bad=bad+1; if bad<4 then print('BAD',i,id,m) end else n=n+1
    if #m.moves==0 then nomove=nomove+1; if nomove<12 then print('NOMOVES',i,id) end end
    for _,mv in ipairs(d.learnset or {}) do if type(mv.move)~='string' then badmove=badmove+1 end end
    for _,a in ipairs(d.abilities) do if type(a)~='string' then badab=badab+1 end end
    for _,e in ipairs(d.evolutions or {}) do if type(e.into)~='string' then badevo=badevo+1 end end end end end
assert(bad==0 and badmove==0 and badab==0 and badevo==0 and n>=1430,'FAIL species'); print('PASS species built',n,'bad',bad,'no moves',nomove,'raw learn moves',badmove,'raw abil',badab,'raw evo',badevo)
local w,wb=0,{}; local function sp(v) if type(v)=='string' then return Data.pokemon[v] and v end return order[v] end
local function walk(t,d) for k,v in pairs(t) do if type(v)=='table' then if v.species~=nil then w=w+1; if not sp(v.species) then wb[tostring(v.species)]=true end end if d<9 then walk(v,d+1) end end end end
walk(Data.encounters or {},0); local e=w; walk(Data.trainers or {},0); local l={} for k in pairs(wb) do l[#l+1]=k end
for _,x in ipairs(l) do assert(x=='0' or x=='65535','FAIL unresolved species '..x) end; print('PASS wild rows',e,'trainer rows',w-e,'unresolved',#l,table.concat(l,' ',1,math.min(#l,20)))
print('PASS all species')
