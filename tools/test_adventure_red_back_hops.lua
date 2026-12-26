-- tools/test_adventure_red_back_hops.lua -- actions $AE-$B1 and $BA-$C1 face one way and move the other (ROM 08F80904, 08F80CD8).
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub'); require('src.core.GameVersion').set('adventure_red')
local G=require('src.script.Gen3Commands'); local Ops=require('src.import.Gen3ScriptOps')
local dirs={'down','up','left','right'}; local opp={down='up',up='down',left='right',right='left'}
for _,q in ipairs({{0xAE,1,false},{0xBA,2,true},{0xBE,1,true}}) do for i,d in ipairs(dirs) do
  local id=q[1]+i-1
  -- the label a cache made before the fix carries, the raw one, and what the importer writes now
  for _,label in ipairs({'jump_'..d,('movement_%02X'):format(id),Ops.movementName(id,'adventure_red')}) do
    local s=G.movementSteps({{label,id}}); local st=s[1]
    assert(#s==1 and st.kind=='walk' and st.dir==opp[d] and st.facing==d and st.keepFacing and st.count==q[2] and (st.jump or false)==q[3],('FAIL %02X %s'):format(id,label))
  end
end end
local s=G.movementSteps({{'jump_right',0x51}}); assert(s[1].dir=='right' and s[1].count==1,'FAIL the cartridge\'s own jump goes forward')
print('PASS backward hops')
