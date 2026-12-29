-- Adventure Red: the first TM brings the TM Case, the first Berry the Berry Pouch; older saves get them on load.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub'); require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data'); Data:load(); local Bag=require('src.inventory.Bag')
local s={inventory={}}; assert(Bag.add(s,'POTION',1,Data)); assert(not s.inventory.TM_CASE and not s.inventory.BERRY_POUCH)
assert(Bag.add(s,'TM39',1,Data) and s.inventory.TM_CASE==1 and not s.inventory.BERRY_POUCH,'TM Case with the first TM')
assert(Bag.add(s,'ORAN_BERRY',2,Data) and s.inventory.BERRY_POUCH==1,'Berry Pouch with the first Berry')
assert(Bag.add(s,'TM21',1,Data) and s.inventory.TM_CASE==1)
local old={inventory={TM39=1,CHERI_BERRY=3}}; assert(Bag.repairFireRedTMCase(old,Data) and old.inventory.TM_CASE==1 and old.inventory.BERRY_POUCH==1,'repair')
assert(not Bag.repairFireRedTMCase(old,Data),'only once'); assert(not Bag.repairFireRedTMCase({inventory={POTION=1}},Data),'not needed')
local listed={} for _,id in ipairs(Bag.order(old)) do listed[id]=true end; assert(listed.TM_CASE and listed.BERRY_POUCH,'listed in the bag')
print('PASS adventure red bag holders')
