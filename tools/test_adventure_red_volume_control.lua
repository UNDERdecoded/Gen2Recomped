-- tools/test_adventure_red_volume_control.lua
-- The volume's Play state machine (no GPU): opening, boot exactly once,
-- Start skips, idle/unfocused freeze, canvas rebuild key, perf guard.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
local Volume=require('src.ui.AdventureRedVolume')
local checks=0
local function check(ok,msg) assert(ok,'FAIL '..msg); checks=checks+1; print('PASS '..msg) end
local v=Volume.newState()                     -- no GPU objects
check(v:press(nil)==true and v.phase=='opening','click starts opening')
check(v:press(nil)==true and v.phase=='opening','second click while opening is swallowed')
for _=1,30 do v:update(1/60,true) end
check(v:consumeOpened()==false,'not finished at 0.5 s')
for _=1,10 do v:update(1/60,true) end
check(v:consumeOpened()==true,'opened after 0.6 s')
check(v:consumeOpened()==false,'consumeOpened fires exactly once')
local k=Volume.newState(); k:press(nil); k:update(1/60,true)
check(k:press('key')==true and k:consumeOpened()==true,'Start during opening skips to boot')
local i=Volume.newState()
for _=1,(30*60+5) do i:update(1/60,true) end
check(i.frozen==true,'idle 30 s freezes the pose')
i:update(1/60,true,true)
check(i.frozen==false,'input wakes it')
local u=Volume.newState(); u:update(1/60,false)
check(u.frozen==true,'unfocused window freezes')
local bg=Volume.newState(); bg:press(nil)
for _=1,40 do bg:update(1/60,false) end
check(bg:consumeOpened()==true,'opening still completes while the window is unfocused (alt-tab after Play)')
local s=Volume.newState()
check(s:_canvasKey(300,400,1)==s:_canvasKey(300,400,1) and s:_canvasKey(300,400,1)~=s:_canvasKey(300,401,1),'canvas rebuilt only when size/DPI changes')
local g=Volume.newState(); for _=1,60 do g:_recordDrawMs(5.0) end
check(g.fallback==true,'perf guard trips at >4 ms average over 60 frames')
local ok=Volume.newState(); for _=1,120 do ok:_recordDrawMs(0.3) end
check(ok.fallback==false,'a cheap draw never trips the guard')
-- the launcher renders in update (prepare) and only blits in draw, so the
-- 3D pass never runs inside the panel's scissor/stencil state
check(type(Volume.prepare)=='function' and type(Volume.blit)=='function','prepare/blit split exists')
local b=Volume.newState()
local r=b:blit(0,0,300,400)
check(r and r.width==0 and r.height==0,'blit before any prepare draws nothing and has an empty hit rect')
print(('ALL %d CHECKS PASSED'):format(checks))
