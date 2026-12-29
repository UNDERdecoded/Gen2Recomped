-- tools/test_adventure_red_launcher_hook.lua
-- RomImporter routes Adventure Red's Play through the manga volume and
-- boots exactly once; every other version's play() is unchanged.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
love.mouse=love.mouse or {}
love.mouse.isCursorSupported=love.mouse.isCursorSupported or function() return false end
package.loaded['src.translation.Service']=package.loaded['src.translation.Service'] or
  {update=function() end,setLauncher=function() end,enqueueLauncher=function() end,
   launcherLookup=function(t) return t end,message=nil}
local RomImporter=require('src.import.RomImporter')
local Volume=require('src.ui.AdventureRedVolume')
local checks=0
local function check(ok,msg) assert(ok,'FAIL '..msg); checks=checks+1; print('PASS '..msg) end
local booted={}
local function fake(volume)
  local o=setmetatable({ready={adventure_red=true,firered=true},workState='idle',android=true,
    onComplete=function(v) booted[#booted+1]=v end},{__index=RomImporter})
  o._arVolumeObj=volume
  return o
end
local function vol()
  local v=Volume.newState(); v.available=function() return true end; v.release=function() end
  return v
end

local v1=vol(); local r=fake(v1)
r:play('adventure_red')
check(#booted==0 and v1.phase=='opening','Adventure Red Play opens the book first')
r:play('adventure_red')
check(#booted==0,'second click during opening ignored')
for _=1,40 do v1:update(1/60,true) end
r:_arAfterOpen()
check(#booted==1 and booted[1]=='adventure_red','boots once the cover has opened')
r:_arAfterOpen()
check(#booted==1,'never boots twice')

booted={}; local r2=fake(nil)
r2:play('firered')
check(#booted==1 and booted[1]=='firered','other versions boot immediately, unchanged')

booted={}; local v3=vol(); local r3=fake(v3)
r3:play('adventure_red'); r3:play('adventure_red','key'); r3:_arAfterOpen()
check(#booted==1,'Start during opening skips straight to boot')

booted={}; local r4=fake(false)
r4:play('adventure_red')
check(#booted==1,'no volume (old cache) -> plain Play still boots')
-- the tab row must offer Adventure Red (a registered, importable version
-- without a chip has "no way in"); the chip table is local to _drawTabBar,
-- so this is a source contract, confirmed visually in the launcher
local src=io.open('src/import/RomImporter.lua','rb'):read('*a')
local bar=src:match('function RomImporter:_drawTabBar(.-)\nend\n') or src:match('function RomImporter:_drawTabBar(.-)\r\nend\r\n') or ''
check(bar:find('id = "adventure_red", letter = "AR"',1,true)~=nil,'tab bar has an AR chip')
local fr=bar:find('id = "firered"',1,true); local ar=bar:find('id = "adventure_red"',1,true); local em=bar:find('id = "emerald"',1,true)
check(fr and ar and em and fr<ar and ar<em,'AR chip sits between FireRed and Emerald (GameVersion.ORDER)')
-- the hero row: under the title, above the ROM card, sized from the panel so
-- it holds on phones (portrait/landscape), tablets and desktops
local H=RomImporter.arHeroHeight
check(type(H)=='function','RomImporter.arHeroHeight exists')
local desk=H(1400,900,1)        -- desktop panel
check(desk>=600 and desk<=900,'desktop: a big book ('..desk..')')
local phone=H(360,700,1)         -- portrait phone panel
check(phone*0.75<=360 and phone>=260,'portrait phone: fits the width ('..phone..')')
local land=H(800,300,1)          -- landscape phone panel (short)
check(land>=260,'short landscape: never below the minimum; the panel scrolls ('..land..')')
check(H(1400,900,2)==math.min(900*2,math.max(260*2,math.min(900*0.75,1400/0.75*0.95))),'scales with the UI scale')
-- update() renders the book (prepare); draw only blits it
local src2=io.open('src/import/RomImporter.lua','rb'):read('*a')
check(src2:find('_arVolumeObj:prepare(',1,true)~=nil,'launcher prepares the book in update')
check(src2:find('vol:blit(',1,true)~=nil,'launcher hero only blits')
-- landscape: the book takes a left column and the cards sit beside it
local Wd=RomImporter.arWideLayout
check(type(Wd)=='function','RomImporter.arWideLayout exists')
local d16=Wd(1550,800,60,1)
check(d16 and d16.heroH>=600 and d16.bookW>d16.cardW and d16.cardW<=520,'16:9 desktop: the book is the main column, cards one compact column')
local d43=Wd(990,640,60,1)
check(d43 and d43.cardW>=340 and d43.bookW>d43.cardW,'4:3 desktop: book wider than the readable card column')
local lp=Wd(840,330,60,1)
check(lp and lp.heroH>=260 and lp.cardW>=340,'landscape phone: side by side, book at its minimum')
check(Wd(400,800,60,1)==nil and Wd(900,900,60,1)==nil,'portrait and square panels keep the stacked hero row')
check(Wd(500,300,60,1)==nil,'too narrow for a readable card column -> stacked')
local gp=src:sub(src:find('function RomImporter:_drawGamePanel',1,true) or 1)
check(gp:find('local arWide = arVol and',1,true)~=nil,'wide layout only when the Adventure Red volume is up (other games untouched)')
print(('ALL %d CHECKS PASSED'):format(checks))
