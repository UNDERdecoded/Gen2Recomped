-- Adventure Red: prize clerks give the price in a variable; friendship starts at the species value and grows by walking.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub'); require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data'); Data:load()
local C=require('src.script.Commands'); local G=require('src.script.Gen3Commands'); local P=require('src.pokemon.Pokemon')
local save={party={P.new(Data,'EEVEE',20)},flags={},gen3Vars={},coins=9999}; local ctx={save=save,game={data=Data,save=save}}
G.setVar(save,0x4002,180); C.g3_add_coins(ctx,-0x4002); assert(save.coins==9819,'the price is read from the variable'); C.g3_add_coins(ctx,50); assert(save.coins==9869,'a plain number')
local m=save.party[1]; local start=m.happiness; assert(start==(Data.pokemon.EEVEE.friendship or 70),'starting friendship')
for _=1,128*10 do require('src.pokemon.Gen3Friendship').step(Data,save,nil,function() return 0 end) end
assert(m.happiness==start+10,'grows every 128 steps'); require('src.pokemon.Evolution').changeHappiness(m,'LEVELUP'); assert(m.happiness>start+10,'and by levelling')
local E=require('src.pokemon.Evolution'); m.happiness=255
local game={data=Data,save=save,overworld={map={def={weather=0}}}}
local function up(sp,level,change) local mon=P.new(Data,sp,level); mon.happiness=0; if change then change(mon) end; return E.pendingFor(game,mon,{kind='levelup'}) end
assert(up('GOLBAT',30)==nil and up('GOLBAT',30,function(x) x.happiness=220 end)=='CROBAT','Golbat evolves by friendship')
-- the hack's own methods, each on a species that has it, with the condition met and not met
local real=os.getenv; local hour='12'; os.getenv=function(k) if k=='POKEPORT_ARC_HOUR' then return hour end return real(k) end
local seen={}
for sp,def in pairs(Data.pokemon) do if type(def)=='table' then for _,row in ipairs(def.evolutions or {}) do
  local n=tonumber(row.method)
  if n and n>=16 and n<=25 and not seen[n] and #def.evolutions<8 then
    local mon=P.new(Data,sp,math.max(5,n>=17 and n<=22 and tonumber(row.param) or 5)); mon.happiness=0; mon.moves={}
    local check=E.METHODS['AR_'..n].check; local lv={kind='levelup'}
    hour=(n==21 or n==23) and '23' or '12'; game.overworld.map.def.weather=n==20 and 3 or 0
    if n==18 then mon.gender='male' elseif n==19 then mon.gender='female' end
    if n==17 then save.party[2]=P.new(Data,'MURKROW',5) end
    if n==23 or n==24 then mon.item=Data.constants.itemOrder[row.param] end
    if n==16 then mon.moves={{id='MOONBLAST',pp=5}} elseif n==25 then for id,mv in pairs(Data.moves) do if mv.index==row.param then mon.moves={{id=id,pp=5}} end end end
    local yes=check(game,mon,row,lv)
    if n==18 then mon.gender='female' elseif n==19 then mon.gender='male' end
    if n==17 then save.party[2]=nil end
    mon.moves={}; if n==23 or n==24 then mon.item=nil end
    if n==20 then game.overworld.map.def.weather=0 end; if n==21 then hour='12' elseif n==22 then hour='23' end
    local no=check(game,mon,row,lv)
    assert(yes and not no,('method %d on %s: %s then %s'):format(n,sp,tostring(yes),tostring(no))); seen[n]=sp
  end
end end end
local list={} for n=16,25 do list[#list+1]=n..'='..tostring(seen[n]) end print(table.concat(list,' '))
local a=P.new(Data,'GOLBAT',30); a.item='ORAN_BERRY'; E.apply(game,a,'CROBAT',24); assert(a.item==nil,'the held item is used up')
print('PASS adventure red coins and friendship')
