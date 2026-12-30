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
ok(J.ORANGE_READY and #J.rows(fresh,'orange')==#J.main()-#J.KANTO,'the Orange Islands have a row for each chapter')
J.ORANGE_READY=false; ok(#J.rows(fresh,'orange')==1 and J.rows(fresh,'orange')[1].title=='COMING SOON','the Orange Islands can be closed again'); J.ORANGE_READY=true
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

-- THE BONUS GUIDES: one for every bonus chapter, in an order that never goes back, readable on one card
do
  local C=require('src.world.AdventureRedJournal'); local was=C.ORANGE_READY; C.ORANGE_READY=true
  local m=0; local function yes(c,t) assert(c,'FAIL '..t); m=m+1 end
  local function S(...) local f={} for _,v in ipairs{...} do f[('FLAG_G3_%04X'):format(v)]=true end return {flags=f} end
  local seen={}
  for _,b in ipairs(C.BONUS) do
    local g=C.GUIDE[b[1]]; yes(g and #g>0,'a guide for '..tostring(b[1])); seen[b[1]]=true
    yes(b[5],'an end flag for '..tostring(b[1]))
    local ends=false; for _,s in ipairs(g) do if s[1]==b[5] then ends=true end end; yes(ends,'the guide of '..tostring(b[1])..' ends with the chapter')
    local new=C.guide(S(),b[1]); yes(new.now==1 and new.steps[1].state=='now','guide '..tostring(b[1])..' starts at its first step')
    -- played in order, each step in turn is the one to do
    local f={}
    for i,s in ipairs(g) do
      local now=C.guide(S(unpack(f)),b[1]).now
      yes(now==i or b[1]==61 or b[1]==59,('guide %s step %d comes in turn (%s)'):format(tostring(b[1]),i,tostring(now))); f[#f+1]=s[1]
    end
    local all=C.guide(S(unpack(f)),b[1]); yes(not all.now,'guide '..tostring(b[1])..' is over'); for _,s in ipairs(all.steps) do yes(s.state=='done','all ticked') end
    yes(C.bonusOver(S(unpack(f)),b),'chapter over')
    for _,s in ipairs(g) do yes(#s[2]<=205,('short enough: %s (%d)'):format(s[2],#s[2])) end
  end
  for k=1,70 do yes(seen[k],'bonus '..k..' is listed') end; yes(seen['61B'],'61B is listed')
  for k in pairs(C.GUIDE) do yes(seen[k],'no guide without a chapter') end
  -- parts that can be played in any order
  local g=C.guide(S(0x80,0x8A,0x94,0x214,0x215,0x216,0x21C),15); yes(g.now==7 and g.steps[9].state=='done' and g.steps[8].state=='later','the lake: Andrew first')
  -- the tower was climbed for the main story before: that does not begin the Abandoned Gym
  g=C.guide(S(0xE3,0xE7),6); yes(g.now==1,'the Pokémon Tower alone is not chapter 6')
  -- two ends
  yes(C.bonusOver(S(0x1145,0x114E),C.BONUS[59]) and not C.guide(S(0x1145,0x114E),59).now,'the portal left alone ends the Haunted House')
  yes(not C.bonusOver(S(0x1145,0x114E,0x114F),C.BONUS[59]),'inside the portal it goes on')
  local b61; for _,b in ipairs(C.BONUS) do if b[1]=='61B' then b61=b end end
  yes(C.bonusState(S(0x1122),b61,55)=='open' and C.bonusState(S(0x1129),b61,55)=='later','61B only after saving Pink')
  C.ORANGE_READY=was; print(('PASS bonus guides: %d checks'):format(m))
end
