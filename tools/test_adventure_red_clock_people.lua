-- tools/test_adventure_red_clock_people.lua -- the imported S080D4D8 (ON_TRANSITION of Pewter, Cerulean's routes ...) really lowers to clock
-- compares, and they answer as the cartridge's: night (flag 0x34 path) before 5 and from 19, day otherwise.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data'); Data:load()
local DayNight=require('src.world.AdventureRedDayNight')
local Commands=require('src.script.Commands')
local n=0
local function check(ok,m) assert(ok,'FAIL '..m); n=n+1; print('PASS '..m) end
local rows
for _,k in ipairs({'map_scripts','gen3_map_scripts'}) do local s=Data[k]; if s then rows=(s.scripts or s).S080D4D8 or (s.scripts and s.scripts.S080D4D8) end if rows then break end end
if rows then
  local seen={}
  for _,r in ipairs(rows) do if r[1]=='compare_addr_to_value' then seen[#seen+1]=r[2]..':'..r[3] end end
  check(seen[1]=='50353474:5' and seen[2]=='50353474:19','the script compares the hour with 5 and 19')
end
local ctx={save={flags={},gen3Vars={}}}
for _,t in ipairs({{0,true},{4,true},{5,false},{12,false},{18,false},{19,true},{23,true}}) do
  DayNight.currentHour=function() return t[1] end
  Commands.g3_compare_clock(ctx,'hour',5); local less5=ctx.g3Compare==0
  Commands.g3_compare_clock(ctx,'hour',19); local ge19=ctx.g3Compare==1 or ctx.g3Compare==2
  check((less5 or ge19)==t[2],('hour %d is %s'):format(t[1],t[2] and 'night' or 'day'))
end
DayNight.currentWeekday=function() return 2 end
Commands.g3_compare_clock(ctx,'weekday',2); check(ctx.g3Compare==1,'weekday 2 equals 2')
print(('ALL %d CHECKS PASSED'):format(n))
