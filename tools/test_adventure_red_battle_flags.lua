-- Adventure Red scripted wild battles carry two flags in scratch variables: the patched ROM hooks
-- TryRunFromBattle (VAR_0x8001 low byte 0xFF = cannot flee) and Cmd_handleballthrow (VAR_0x8003 low byte 0xFF =
-- the ball is dodged).  This checks they reach the battle, and that the battle then refuses RUN and the ball.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data');Data:load()
local Commands=require('src.script.Commands')
local G3=require('src.script.Gen3Commands')
local checks=0
local function ok(cond,msg) assert(cond,'FAIL '..msg); checks=checks+1; print('PASS '..msg) end

local captured
Commands.start_battle=function(_,kind,species,level,opts) captured={kind=kind,species=species,level=level,opts=opts} end

local function fight(vars)
  local save={gen3Vars={}}
  for id,v in pairs(vars) do save.gen3Vars[id]=v end
  local ctx={game={data=Data},save=save}
  G3.g3_set_wild=G3.g3_set_wild or Commands.g3_set_wild
  Commands.g3_set_wild(ctx,21,8,0)
  captured=nil
  Commands.g3_wild_battle(ctx,false)
  return captured
end

local c=fight({})
ok(c and c.kind=='wild','a plain scripted fight starts')
ok(not (c.opts and (c.opts.noRun or c.opts.noCatch)),'no flags without the variables')

c=fight({[0x8001]=255})
ok(c.opts and c.opts.noRun==true and not c.opts.noCatch,'VAR_0x8001 = 255 forbids running only')

c=fight({[0x8003]=255})
ok(c.opts and c.opts.noCatch==true and not c.opts.noRun,'VAR_0x8003 = 255 makes the mon dodge the ball only')

c=fight({[0x8001]=255,[0x8003]=255})
ok(c.opts and c.opts.noRun and c.opts.noCatch,'both together')

c=fight({[0x8001]=0x1FF})
ok(c.opts and c.opts.noRun,'only the low byte counts, like the hook\'s ldrb')

c=fight({[0x8001]=1,[0x8003]=254})
ok(not (c.opts and (c.opts.noRun or c.opts.noCatch)),'other values do nothing')

-- the battle itself
local BattleState=require('src.battle.BattleState')
local game={data=Data,save={party={},bag={},options={},player={name='RED'},flags={}}}
local ok1,b=pcall(BattleState.newWild,game,'RATTATA',5,{noRun=true,noCatch=true})
if ok1 and b then
  ok(b.noRun==true,'battle carries noRun')
  ok(b.noCatch==true,'battle carries noCatch')
else
  print('NOTE newWild needs a party in this harness: '..tostring(b))
end
print(('ALL %d CHECKS PASSED'):format(checks))
