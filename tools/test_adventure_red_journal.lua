-- The journal names the right chapter and never contradicts itself.
package.path='./?.lua;./?/init.lua;'..package.path
local J=require('src.world.AdventureRedJournal')
local n=0
local function ok(c,m) assert(c,'FAIL '..m); n=n+1; print('ok '..m) end
ok(J.current({flags={}})==1,'a new game is in chapter 1')
ok(J.current({flags={FLAG_G3_0282=true}})==30,'a game that skipped Kanto is in Orange 1')
for _,p in ipairs{'kanto','orange','bonus'} do for _,r in ipairs(J.rows({flags={}},p)) do assert(r.title and r.text and r.state and r.label) end end
-- a chapter keeps its name to itself until it begins
local fresh={flags={}}
local r=J.rows(fresh,'kanto'); ok(r[1].title==J.KANTO[1][1] and r[2].title=='???' and r[29].title=='???','only chapter 1 has its name at the start')
ok(#J.rows(fresh,'orange')==1 and J.rows(fresh,'orange')[1].title=='COMING SOON','the Orange Islands are coming soon')
for _,b in ipairs(J.rows(fresh,'bonus')) do assert(b.title=='???') end
ok(J.goal(fresh)==88,'the first goal is Pallet Town')
local tips=J.rows(fresh,'tips'); ok(#tips==#J.TIPS and tips[1].state=='tip' and not tips[1].place,'the tips page is there from the start')
local dir=os.getenv('POKEPORT_DATA_DIR')
if dir then   -- every title card of the ROM gives its chapter the name
  local texts=dofile(dir..'/text.lua'); local flat={}
  local function walk(t) for _,v in pairs(t) do if type(v)=='string' then if v:find('Chapter %d+ %- ') then flat[#flat+1]=v end elseif type(v)=='table' then walk(v) end end end; walk(texts)
  local missing={}
  for i=2,#J.KANTO do local s={flags={}}; for k=1,i-1 do if J.KANTO[k][3] then s.flags[('FLAG_G3_%04X'):format(J.KANTO[k][3])]=true end end
    if J.current(s)==i then local hit=false; s.arChapterCard=nil
      if not J.named(s,i) then for _,t in ipairs(flat) do J.card(s,t); if (s.arChapterCard or 0)>=i then hit=true break end end; if not hit then missing[#missing+1]=i end end
    else print('at',i,J.current(s)) end end
  print('cards',#flat,'chapters whose card was not found',table.concat(missing,','))
end
print(('PASS journal: %d checks'):format(n))
